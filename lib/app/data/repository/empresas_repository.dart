// lib/app/data/repository/empresas_repository.dart

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value, InsertMode;
import 'package:uuid/uuid.dart';

import '../../utils/env.dart';
import '../local/db.dart';
import '../local/empresas_dao.dart'; // Importa o novo DAO

class EmpresasRepository {
  final EmpresasDao dao; // Usa o DAO de Empresas
  final AppDatabase db;

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: Env.API_URL,
      headers: {'x-api-key': Env.API_TOKEN},
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
    ),
  );

  // Chave específica para o 'since' do pull de empresas
  final String _lastSyncKey = 'last_sync_at_empresas';

  EmpresasRepository(this.dao, this.db);

  // UI consome do local
  Stream<List<EmpresaRow>> watchAll() => dao.watchAll();

  // (Opcional) Se precisar de criar/atualizar empresas localmente
  Future<void> createOrUpdate(Map<String, dynamic> json) async {
    final String id =
        (json['client_id'] as String?) ?? (json['id'] as String?) ?? const Uuid().v4();
    final int version = (json['version'] as int?) ?? 0;

    final String payload = EmpresasDao.mergePayloadJson(
      id,
      version,
      jsonEncode(json),
    );

    await db.transaction(() async {
      await dao.upsertLocal(
        EmpresasCompanion.insert(
          id: id,
          version: Value(version),
          nome: json['nome'] as String,
          cnpj: Value(json['cnpj'] as String?),
          payloadJson: payload,
          updatedAt: DateTime.now(), // Será atualizado no PUSH
          deletedAt: const Value.absent(),
        ),
        markDirty: true,
      );

      await db.into(db.outboxOps).insert(
            OutboxOpsCompanion.insert(
              opId: const Uuid().v4(),
              entity: 'empresas', // entidade correta
              entityId: id,
              opType: 'upsert',
              payload: jsonEncode({'client_id': id, ...json}),
            ),
            mode: InsertMode.insertOrIgnore,
          );
    });
  }

  // (Opcional) Se precisar de apagar empresas localmente
  Future<void> delete(String id) async {
    await db.transaction(() async {
      await dao.markDeletedLocal(id);

      await db.into(db.outboxOps).insert(
            OutboxOpsCompanion.insert(
              opId: const Uuid().v4(),
              entity: 'empresas', // entidade correta
              entityId: id,
              opType: 'delete',
              payload: jsonEncode({'client_id': id}),
            ),
            mode: InsertMode.insertOrIgnore,
          );
    });
  }

  // === SYNC ===
  Future<void> syncOnce() async {
    await _push();
    await _pull();
  }

  Future<void> _push() async {
    // Procura ops pendentes apenas para 'empresas'
    final pending = await (db.select(db.outboxOps)
          ..where((t) => t.entity.equals('empresas')))
        .get();

    if (pending.isEmpty) return;

    for (final op in pending) {
      try {
        final payload = jsonDecode(op.payload) as Map<String, dynamic>;

        final res = await _dio.post(
          '/api/v1/sync/push', // Endpoint de PUSH genérico
          data: {
            'ops': [
              {
                'op_id': op.opId,
                'entity': op.entity,
                'type': op.opType,
                'payload': payload,
              }
            ]
          },
        );

        // sucesso
        if (res.data is Map && res.data['result'] is List) {
          final List result = res.data['result'];
          if (result.isNotEmpty) {
            final server = result.first as Map<String, dynamic>;

            await db.transaction(() async {
              await (db.delete(db.outboxOps)
                    ..where((t) => t.opId.equals(op.opId)))
                  .go();

              final String clientId =
                  (server['client_id'] as String?) ?? op.entityId;

              // Atualiza a tabela de empresas
              await (db.update(db.empresas)
                    ..where((t) => t.id.equals(clientId)))
                  .write(
                EmpresasCompanion(
                  version: Value((server['version'] ?? 0) as int),
                  updatedAt:
                      Value(_parseDate(server['updated_at']) ?? DateTime.now()),
                  deletedAt: Value(_parseDate(server['deleted_at'])),
                  dirty: const Value(false),
                  dirtyOp: const Value(null),
                ),
              );
            });
          }
        }
      } on DioException catch (e) {
        // conflito: atualiza local com servidor (server-wins)
        if (e.response?.statusCode == 409 &&
            e.response?.data is Map &&
            e.response!.data['server'] != null) {
          final server = e.response!.data['server'] as Map<String, dynamic>;
          final String clientId =
              (server['client_id'] as String?) ?? op.entityId;

          await db.transaction(() async {
            await db.into(db.empresas).insertOnConflictUpdate(
                  EmpresasCompanion.insert(
                    id: clientId,
                    version: Value((server['version'] ?? 0) as int),
                    nome: server['nome'] as String,
                    cnpj: Value(server['cnpj'] as String?),
                    payloadJson: jsonEncode(server),
                    updatedAt:
                        _parseDate(server['updated_at']) ?? DateTime.now(),
                    deletedAt: Value(_parseDate(server['deleted_at'])),
                  ),
                );
            // remove a op em conflito
            await (db.delete(db.outboxOps)..where((t) => t.opId.equals(op.opId)))
                .go();
          });
        } else {
          // marca tentativa/erro
          await (db.update(db.outboxOps)..where((t) => t.opId.equals(op.opId)))
              .write(
            OutboxOpsCompanion(
              attempts: Value(op.attempts + 1),
              lastError: Value(e.message ?? 'error'),
            ),
          );
        }
      }
    }
  }

  Future<void> _pull() async {
    final last = await dao.getKV(_lastSyncKey); // Usa a chave correta
    final res =
        await _dio.get('/api/v1/sync/pull', queryParameters: {'since': last});

    // Espera que o pull genérico traga uma chave 'empresas'
    if (!(res.data is Map) || res.data['empresas'] is! List) return;

    final items = (res.data['empresas'] as List).cast<Map<String, dynamic>>();

    await db.transaction(() async {
      for (final it in items) {
        final String clientId =
            (it['client_id'] as String?) ?? (it['id']?.toString() ?? const Uuid().v4());

        await db.into(db.empresas).insertOnConflictUpdate(
              EmpresasCompanion.insert(
                id: clientId,
                version: Value((it['version'] ?? 0) as int),
                nome: it['nome'] as String,
                cnpj: Value(it['cnpj'] as String?),
                payloadJson: jsonEncode(it),
                updatedAt: _parseDate(it['updated_at']) ?? DateTime.now(),
                deletedAt: Value(_parseDate(it['deleted_at'])),
              ),
            );
      }
      await dao.saveKV(
          _lastSyncKey, DateTime.now().toUtc().toIso8601String());
    });
  }

  // Utils
  DateTime? _parseDate(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    final s = v.toString();
    try {
      return DateTime.parse(s);
    } catch (_) {
      return null;
    }
  }
}