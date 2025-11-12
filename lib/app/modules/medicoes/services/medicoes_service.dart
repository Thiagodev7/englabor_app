import '../../../data/repository/medicoes_repository.dart';
import '../../../sync/sync_engine.dart';

class MedicoesService {
  final MedicoesRepository _repo;
  final SyncEngine _syncEngine;

  MedicoesService(this._repo, this._syncEngine);

  Future<String> create(Map<String, dynamic> dto) async {
    final payload = Map<String, dynamic>.from(dto);
    final id = await _repo.createOrUpdate(payload);
    await _trySync();
    return id;
  }

  Future<String> update(String clientId, Map<String, dynamic> dto) async {
    final payload = Map<String, dynamic>.from(dto)..['client_id'] = clientId;
    final id = await _repo.createOrUpdate(payload);
    await _trySync();
    return id;
  }

  Future<List<Map<String, dynamic>>> listByFuncionario(int funcId) {
    return _repo.listByFuncionario(funcId);
  }

  Stream<List<Map<String, dynamic>>> watchByFuncionario(int funcId) {
    return _repo.watchByFuncionario(funcId);
  }

  Future<Map<String, dynamic>?> latestByFuncionario(int funcId) {
    return _repo.latestByFuncionario(funcId);
  }

  Future<void> triggerSync() => _trySync();

  Future<void> _trySync() async {
    try {
      await _syncEngine.syncNow();
    } catch (_) {
      // Ignora erros de sincronização imediata; o mecanismo de background tentará novamente.
    }
  }
}
