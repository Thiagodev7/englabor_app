// lib/app/data/local/db.dart
import 'package:drift/drift.dart';
import 'package:drift_sqflite/drift_sqflite.dart';
import 'package:englabor_app/app/data/local/empresas_dao.dart';
import 'package:englabor_app/app/data/local/funcionarios_dao.dart';
import 'package:englabor_app/app/data/local/medicoes_dao.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'db.g.dart';

// ADIÇÃO 1: Tabela de Empresas
@DataClassName('EmpresaRow')
class Empresas extends Table {
  // Chave primária local (ex: UUID v4 ou o ID do servidor se for estável)
  TextColumn get id => text()();
  IntColumn get version => integer().withDefault(const Constant(0))();

  // Campos denormalizados para pesquisa e exibição offline
  TextColumn get nome => text()();
  TextColumn get cnpj => text().nullable()();

  // Armazena o JSON completo vindo do servidor
  TextColumn get payloadJson => text()();
  DateTimeColumn get updatedAt => dateTime()(); // Timestamp do servidor
  DateTimeColumn get deletedAt => dateTime().nullable()();

  // Campos de controlo de sincronização
  BoolColumn get dirty => boolean().withDefault(const Constant(false))();
  TextColumn get dirtyOp => text().nullable()(); // 'upsert' | 'delete'
  DateTimeColumn get localCreatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get localUpdatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

// ADIÇÃO 2: Tabela de Funcionários
@DataClassName('FuncionarioRow')
class Funcionarios extends Table {
  TextColumn get id => text()(); // Chave primária local
  IntColumn get version => integer().withDefault(const Constant(0))();

  // Chave estrangeira para a tabela local de Empresas
  TextColumn get empresaId => text().references(Empresas, #id)();

  // Campos denormalizados
  TextColumn get nome => text()();
  TextColumn get matricula => text().nullable()();
  TextColumn get setor => text().nullable()();
  TextColumn get ghe => text().nullable()();
  TextColumn get cargo => text().nullable()();
  TextColumn get medicaoStatus => text().withDefault(const Constant('NENHUMA'))();

  // Armazena o JSON completo vindo do servidor
  TextColumn get payloadJson => text()();
  DateTimeColumn get updatedAt => dateTime()(); // Timestamp do servidor
  DateTimeColumn get deletedAt => dateTime().nullable()();

  // Campos de controlo de sincronização
  BoolColumn get dirty => boolean().withDefault(const Constant(false))();
  TextColumn get dirtyOp => text().nullable()(); // 'upsert' | 'delete'
  DateTimeColumn get localCreatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get localUpdatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
// FIM DAS ADIÇÕES

@DataClassName('MedicaoRow')
class Medicoes extends Table {
  TextColumn get id => text()(); // UUID local (client_id)
  IntColumn get version => integer().withDefault(const Constant(0))();
  TextColumn get funcionarioId => text()();
  TextColumn get equipamentoId => text()();
  DateTimeColumn get dataMedicao => dateTime().nullable()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  BoolColumn get dirty => boolean().withDefault(const Constant(false))();
  TextColumn get dirtyOp => text().nullable()(); // 'upsert' | 'delete'
  DateTimeColumn get localCreatedAt =>
      dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get localUpdatedAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('OutboxOpRow')
class OutboxOps extends Table {
  TextColumn get opId => text()(); // UUID v4
  TextColumn get entity => text()(); // 'medicoes', 'empresas', 'funcionarios'
  TextColumn get entityId => text()(); // id local (client_id)
  TextColumn get opType => text()(); // 'upsert' | 'delete'
  TextColumn get payload => text()(); // JSON
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {opId};
}

@DataClassName('KvRow')
class KvStore extends Table {
  TextColumn get k => text()();
  TextColumn get v => text()();
  @override
  Set<Column<Object>> get primaryKey => {k};
}

// ATUALIZAÇÃO 3: Adicionar Empresas e Funcionarios aqui
@DriftDatabase(tables: [
  Empresas,
  Funcionarios,
  Medicoes,
  OutboxOps,
  KvStore
],daos: [ 
  EmpresasDao,
  FuncionariosDao,
  MedicoesDao,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase._(QueryExecutor e) : super(e);

  // Síncrono: o await acontece dentro do LazyDatabase
  static AppDatabase open() {
    return AppDatabase._(
      LazyDatabase(() async {
        final dir = await getApplicationDocumentsDirectory();
        final filePath = p.join(dir.path, 'englabor.db');
        return SqfliteQueryExecutor(path: filePath);
      }),
    );
  }

  @override
  int get schemaVersion => 1;

  // ADIÇÃO 4: Adicionar getters para as novas tabelas
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities =>
      [empresas, funcionarios, medicoes, outboxOps, kvStore];
}