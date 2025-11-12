// lib/app/data/local/empresas_dao.dart
import 'dart:convert';
import 'package:drift/drift.dart';
import 'db.dart';

part 'empresas_dao.g.dart';

@DriftAccessor(tables: [Empresas, OutboxOps, KvStore])
class EmpresasDao extends DatabaseAccessor<AppDatabase> with _$EmpresasDaoMixin {
  EmpresasDao(AppDatabase db) : super(db);

  // Lista somente não-deletados, ordenados por nome
  Stream<List<EmpresaRow>> watchAll() {
    final q = (select(empresas)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.asc(t.nome)]))
        .watch();
    return q;
  }

  // Upsert local com opção de marcar como sujo (dirty)
  Future<void> upsertLocal(EmpresasCompanion data,
      {bool markDirty = false}) async {
    final toWrite = markDirty
        ? data.copyWith(
            dirty: const Value(true),
            dirtyOp: const Value('upsert'),
            localUpdatedAt: Value(DateTime.now()),
          )
        : data;
    await into(empresas).insertOnConflictUpdate(toWrite);
  }

  Future<void> markDeletedLocal(String id) async {
    await (update(empresas)..where((t) => t.id.equals(id))).write(
      EmpresasCompanion(
        deletedAt: Value(DateTime.now()),
        dirty: const Value(true),
        dirtyOp: const Value('delete'),
        localUpdatedAt: Value(DateTime.now()),
      ),
    );
  }

  // Helpers
  Future<EmpresaRow?> findById(String id) =>
      (select(empresas)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<void> saveKV(String k, String v) async {
    await into(kvStore)
        .insertOnConflictUpdate(KvStoreCompanion.insert(k: k, v: v));
  }

  Future<String?> getKV(String k) async {
    final r =
        await (select(kvStore)..where((t) => t.k.equals(k))).getSingleOrNull();
    return r?.v;
  }

  // Serialização do payload local (garante client_id/versão)
  static String mergePayloadJson(String id, int version, String originalJson) {
    final Map<String, dynamic> base = (originalJson.isNotEmpty)
        ? (jsonDecode(originalJson) as Map).cast<String, dynamic>()
        : {};
    base['client_id'] = id;
    base['version'] = version;
    // Campos denormalizados (opcional, mas bom ter)
    if (base.containsKey('nome')) {
      base['nome'] = base['nome'];
    }
    if (base.containsKey('cnpj')) {
      base['cnpj'] = base['cnpj'];
    }
    return jsonEncode(base);
  }
}