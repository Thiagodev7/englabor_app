// lib/app/data/local/funcionarios_dao.dart
import 'dart:convert';
import 'package:drift/drift.dart';
import 'db.dart';

part 'funcionarios_dao.g.dart';

@DriftAccessor(tables: [Funcionarios, OutboxOps])
class FuncionariosDao extends DatabaseAccessor<AppDatabase>
    with _$FuncionariosDaoMixin {
  FuncionariosDao(AppDatabase db) : super(db);

  // Lista somente não-deletados E de uma empresa específica
  Stream<List<FuncionarioRow>> watchByEmpresa(String empresaId) {
    final q = (select(funcionarios)
          ..where((t) => t.deletedAt.isNull())
          // Filtra pela empresa!
          ..where((t) => t.empresaId.equals(empresaId))
          ..orderBy([(t) => OrderingTerm.asc(t.nome)]))
        .watch();
    return q;
  }

  // Upsert local com opção de marcar como sujo (dirty)
  Future<void> upsertLocal(FuncionariosCompanion data,
      {bool markDirty = false}) async {
    final toWrite = markDirty
        ? data.copyWith(
            dirty: const Value(true),
            dirtyOp: const Value('upsert'),
            localUpdatedAt: Value(DateTime.now()),
          )
        : data;
    await into(funcionarios).insertOnConflictUpdate(toWrite);
  }

  Future<void> markDeletedLocal(String id) async {
    await (update(funcionarios)..where((t) => t.id.equals(id))).write(
      FuncionariosCompanion(
        deletedAt: Value(DateTime.now()),
        dirty: const Value(true),
        dirtyOp: const Value('delete'),
        localUpdatedAt: Value(DateTime.now()),
      ),
    );
  }

  // Helpers
  Future<FuncionarioRow?> findById(String id) =>
      (select(funcionarios)..where((t) => t.id.equals(id))).getSingleOrNull();

  // Serialização do payload local (garante client_id/versão)
  static String mergePayloadJson(String id, int version, String originalJson) {
    final Map<String, dynamic> base = (originalJson.isNotEmpty)
        ? (jsonDecode(originalJson) as Map).cast<String, dynamic>()
        : {};
    base['client_id'] = id;
    base['version'] = version;
    return jsonEncode(base);
  }
}