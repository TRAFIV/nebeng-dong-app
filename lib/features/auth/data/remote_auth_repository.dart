import 'package:flutter/foundation.dart';
import 'package:praktikum_mobile/core/network/api_client.dart';
import 'package:praktikum_mobile/core/network/api_exception.dart';
import 'package:praktikum_mobile/core/network/json_reader.dart';
import 'package:praktikum_mobile/core/network/token_store.dart';
import 'package:praktikum_mobile/features/auth/data/auth_repository.dart';
import 'package:praktikum_mobile/features/auth/models/auth_user.dart';

class RemoteAuthRepository implements AuthRepository {
  RemoteAuthRepository(this._api, this._tokens);

  final ApiClient _api;
  final TokenStore _tokens;

  @override
  bool get usesServer => true;

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
  }) async => _openSession(
    await _api.post(
      'auth/login',
      body: {'email': email.trim(), 'password': password},
    ),
  );

  @override
  Future<AuthUser> register({
    required String name,
    required String email,
    required String password,
  }) async => _openSession(
    await _api.post(
      'auth/register',
      body: {'name': name.trim(), 'email': email.trim(), 'password': password},
    ),
  );

  Future<AuthUser> _openSession(Object? json) async {
    final data = asJsonMap(json);
    final user = parseResponse(data.read<Object>('user'), authUserFromJson);
    await _tokens.save(data.read<String>('token'));
    return user;
  }

  @override
  Future<AuthUser?> restore() async {
    final token = await _tokens.read();
    if (token == null || token.isEmpty) return null;
    try {
      final json = await _api.get('me');
      return parseResponse<AuthUser>(json, authUserFromJson);
    } on ApiException catch (error) {
      if (error.kind == ApiErrorKind.unauthorized) await _tokens.clear();
      return null;
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _api.post('auth/logout');
    } on ApiException catch (error) {
      debugPrint('Token belum dicabut di server: ${error.message}');
    } finally {
      await _tokens.clear();
    }
  }
}

AuthUser authUserFromJson(Object? value) {
  final json = asJsonMap(value);
  return AuthUser(
    id: json.read<Object>('id').toString(),
    name: json.read<String>('name'),
    email: json.readOrNull<String>('email'),
  );
}
