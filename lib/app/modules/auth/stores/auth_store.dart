import 'dart:convert';
import 'package:mobx/mobx.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../../../models/user.dart';
import '../services/auth_service.dart';

part 'auth_store.g.dart';

class AuthStore = _AuthStoreBase with _$AuthStore;

abstract class _AuthStoreBase with Store {
  final AuthService _service;
  _AuthStoreBase(this._service) {
    _initConnectivity();
    _loadPrefs();
  }

  // ========= SharedPreferences =========
  static const _kRememberKey   = 'auth.remember';
  static const _kIdentifierKey = 'auth.identifier';
  static const _kPasswordKey   = 'auth.password';
  SharedPreferences? _prefs;

  Future<void> _loadPrefs() async {
    _prefs = await SharedPreferences.getInstance();
    rememberMe = _prefs!.getBool(_kRememberKey) ?? false;
    identifier = _prefs!.getString(_kIdentifierKey) ?? '';
    password   = rememberMe ? (_prefs!.getString(_kPasswordKey) ?? '') : '';
  }

  Future<void> _persistFields() async {
    if (_prefs == null) _prefs = await SharedPreferences.getInstance();
    await _prefs!.setBool(_kRememberKey, rememberMe);
    await _prefs!.setString(_kIdentifierKey, identifier);
    if (rememberMe) {
      await _prefs!.setString(_kPasswordKey, password);
    } else {
      await _prefs!.remove(_kPasswordKey);
    }
  }

  // ========= Estado =========
  @observable
  User? user;

  @observable
  String? token;

  @observable
  String identifier = '';

  @observable
  String password = '';

  @observable
  bool rememberMe = false;

  @action
  void setRememberMe(bool v) {
    rememberMe = v;
    _persistFields();
  }

  @observable
  bool loading = false;

  @observable
  String? errorMessage;

  // fila offline
  ObservableList<Map<String, String>> queue = ObservableList();
  final Connectivity _connectivity = Connectivity();

  void _initConnectivity() {
    _connectivity.onConnectivityChanged.listen((status) {
      if (status != ConnectivityResult.none) _flushQueue();
    });
  }

  Future<void> _flushQueue() async {
    for (var creds in List.of(queue)) {
      try {
        await login(creds['identifier']!, creds['password']!);
        queue.remove(creds);
      } catch (_) {}
    }
  }

  @action
  Future<bool> login(String idf, String pwd) async {
    loading = true;
    errorMessage = null;
    try {
      final res = await _service.login(idf, pwd);
      token = res['token'] as String;
      user  = User.fromJson(res['user'] as Map<String, dynamic>);

      // atualiza campos do store e persiste
      identifier = idf;
      password   = pwd;
      await _persistFields();

      loading = false;
      return true;
    } catch (e) {
      loading = false;
      errorMessage = e.toString().replaceFirst('Exception: ', '');

      if (await _connectivity.checkConnectivity() == ConnectivityResult.none) {
        queue.add({'identifier': idf, 'password': pwd});
      }
      return false;
    }
  }

  @action
  Future<void> logout() async {
    user = null;
    token = null;
    if (!rememberMe) {
      password = '';
    }
    await _persistFields();
  }
}