// lib/app/sync/sync_engine.dart
import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

// Repositórios
import '../data/repository/medicoes_repository.dart';
// --- INÍCIO DAS ADIÇÕES ---
import '../data/repository/empresas_repository.dart';
import '../data/repository/funcionarios_repository.dart';
// --- FIM DAS ADIÇÕES ---

class SyncEngine {
  final MedicoesRepository _medicoesRepo;
  // --- INÍCIO DAS ADIÇÕES ---
  final EmpresasRepository _empresasRepo;
  final FuncionariosRepository _funcionariosRepo;
  // --- FIM DAS ADIÇÕES ---

  Timer? _timer;
  bool _isDisposed = false;
  bool _isSyncing = false;
  final Connectivity _connectivity = Connectivity();

  // ATUALIZAÇÃO: Construtor agora recebe os 3 repositórios
  SyncEngine(
    this._medicoesRepo,
    this._empresasRepo,
    this._funcionariosRepo,
  );

  void start() {
    if (_timer != null || _isDisposed) return;
    debugPrint('[SyncEngine] Iniciando...');

    // Sincroniza imediatamente ao iniciar
    _run();

    // E agenda a sincronização periódica (ex: a cada 5 minutos)
    _timer = Timer.periodic(const Duration(minutes: 5), (timer) {
      _run();
    });

    // Ouve mudanças na conectividade
    _connectivity.onConnectivityChanged.listen((status) {
      if (status != ConnectivityResult.none) {
        debugPrint('[SyncEngine] Conectividade restaurada. Sincronizando...');
        _run(); // Sincroniza ao voltar a ter internet
      }
    });
  }

  Future<void> _run() async {
    if (_isSyncing) {
      debugPrint('[SyncEngine] Sincronização já está em andamento.');
      return;
    }

    final connectivity = await _connectivity.checkConnectivity();
    if (connectivity == ConnectivityResult.none) {
      debugPrint('[SyncEngine] Sem internet. Sincronização adiada.');
      return;
    }

    _isSyncing = true;
    debugPrint('[SyncEngine] Iniciando ciclo de sincronização...');
    try {
      // ATUALIZAÇÃO: Sincroniza todas as entidades
      // (A ordem pode ser importante, ex: Empresas primeiro)
      await _empresasRepo.syncOnce();
      await _funcionariosRepo.syncOnce();
      await _medicoesRepo.syncOnce();

      debugPrint('[SyncEngine] Ciclo de sincronização concluído com sucesso.');
    } catch (e) {
      debugPrint('[SyncCode] Erro no ciclo de sincronização: $e');
    } finally {
      _isSyncing = false;
    }
  }

  void dispose() {
    _isDisposed = true;
    _timer?.cancel();
    _timer = null;
    debugPrint('[SyncEngine] Parado.');
  }
}