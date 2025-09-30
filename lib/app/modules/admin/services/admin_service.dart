

import 'dart:convert';

import 'package:englabor_app/app/models/user.dart';
import 'package:englabor_app/app/utils/env.dart';
import 'package:http/http.dart' as http;

class AdminService {
  final String _baseUrl = Env.API_URL;
  final String _token   = Env.API_TOKEN;


  Future<Map<String, dynamic>> createUser(User user) async {
    final url = Uri.parse('$_baseUrl/api/v1/usuarios');
    final resp = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'x-api-key': _token,
      },
      body: jsonEncode({
        'nome':     user.nome,
        'cpf':      user.cpf,
        'email':    user.email,
        'telefone': user.telefone,
        'role':     user.role,
      }),
    );

    final body = jsonDecode(resp.body) as Map<String, dynamic>;

    if (resp.statusCode == 201 && body['success'] == true) {
      return body['data'] as Map<String, dynamic>;
    } else {
      final msg = body['message'] as String? ?? 'Erro desconhecido';
      throw Exception(msg);
    }
  }
    
}