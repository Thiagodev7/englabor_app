// lib/app/modules/admin/services/users_service.dart
import 'dart:convert';
import 'package:englabor_app/app/models/user.dart';
import 'package:englabor_app/app/utils/api_exception.dart';
import 'package:englabor_app/app/utils/env.dart';
import 'package:http/http.dart' as http;

class UsersService {
  final String base = '${Env.API_URL}/api/v1/usuarios';

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'x-api-key': Env.API_TOKEN,
      };

  Future<Map<String, dynamic>> _decode(http.Response res) async {
    final isJson =
        res.headers['content-type']?.contains('application/json') ?? false;
    final body = isJson
        ? json.decode(utf8.decode(res.bodyBytes))
        : {'message': res.body};
    if (res.statusCode >= 200 && res.statusCode < 300) return body;
    final msg = body['message'] ?? 'Erro ao comunicar com o servidor';
    final details = (body['details'] as List?)
        ?.map((e) => FieldError(e['field'] ?? '', e['message'] ?? ''))
        .toList();
    throw ApiException(msg, details);
  }

  Future<UsersResult> list({
    int page = 1,
    int limit = 20,
    String? q,
    String? role,
    String sortBy = 'created_at',
    String sortDir = 'desc',
  }) async {
    final params = <String, String>{
      'page': '$page',
      'limit': '$limit',
      'sortBy': sortBy,
      'sortDir': sortDir,
    };
    if (q != null && q.trim().isNotEmpty) params['q'] = q.trim();
    if (role != null && role.isNotEmpty) params['role'] = role;

    final uri = Uri.parse(base).replace(queryParameters: params);
    final res = await http.get(uri, headers: _headers);
    final data = await _decode(res);

    final items =
        (data['data']['items'] as List).map((e) => User.fromJson(e)).toList();
    return UsersResult(
      items: items,
      page: data['data']['page'] ?? page,
      limit: data['data']['limit'] ?? limit,
      total: data['data']['total'] ?? items.length,
    );
  }

  Future<User> getById(int id) async {
    final res = await http.get(Uri.parse('$base/$id'), headers: _headers);
    final data = await _decode(res);
    return User.fromJson(data['data']);
  }

  Future<User> create({
    required String nome,
    required String cpf,
    required String email,
    String? telefone,
    required String password,
    String role = 'user',
  }) async {
    final body = json.encode({
      'nome': nome,
      'cpf': cpf,
      'email': email,
      'telefone': telefone,
      'password': password,
      'role': role,
    });
    final res = await http.post(Uri.parse(base), headers: _headers, body: body);
    final data = await _decode(res);
    return User.fromJson(data['data']);
  }

  Future<User> update(
    int id, {
    required String nome,
    required String cpf,
    required String email,
    String? telefone,
    required String role,
  }) async {
    final body = json.encode({
      'nome': nome,
      'cpf': cpf,
      'email': email,
      'telefone': telefone,
      'role': role,
    });
    final res =
        await http.put(Uri.parse('$base/$id'), headers: _headers, body: body);
    final data = await _decode(res);
    return User.fromJson(data['data']);
  }

  // NOVO: resetar a senha para "123mudar" (padrão) — pode customizar

  Future<void> resetPassword(int id, {String newPassword = '123mudar'}) async {
    final body = json.encode({'newPassword': newPassword});
    final res = await http.put(
      Uri.parse('$base/$id/reset-password'),
      headers: _headers,
      body: body,
    );
    await _decode(res);
  }

  Future<void> delete(int id) async {
    final res = await http.delete(Uri.parse('$base/$id'), headers: _headers);
    await _decode(res);
  }
}

class UsersResult {
  final List<User> items;
  final int page;
  final int limit;
  final int total;
  UsersResult(
      {required this.items,
      required this.page,
      required this.limit,
      required this.total});
}
