// lib/app/modules/auth/services/auth_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../../../utils/env.dart';

class AuthService {
  final String _baseUrl = Env.API_URL;
  final String _apiKey  = Env.API_TOKEN;

  /// POST /api/v1/login -> { success, data: { token, user } }
  /// Retorna: { 'token': String, 'user': Map<String, dynamic> }
  Future<Map<String, dynamic>> login(String identifier, String password) async {
    final url = Uri.parse('$_baseUrl/api/v1/login');

    final resp = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'x-api-key': _apiKey, // <- importante: backend valida este header
      },
      body: jsonEncode({
        'identifier': identifier,
        'password': password,
      }),
    );

    Map<String, dynamic> body;
    try {
      body = jsonDecode(resp.body) as Map<String, dynamic>;
    } catch (_) {
      throw Exception('Resposta inválida do servidor');
    }

    if (resp.statusCode == 200 && body['success'] == true) {
      final data = (body['data'] ?? {}) as Map<String, dynamic>;
      final token = data['token'] as String? ?? '';
      final user  = (data['user']  ?? {}) as Map<String, dynamic>;
      if (token.isEmpty) throw Exception('Token ausente na resposta.');
      return {'token': token, 'user': user};
    } else {
      final msg = body['message'] as String? ??
          'Falha no login (${resp.statusCode})';
      throw Exception(msg);
    }
  }
}