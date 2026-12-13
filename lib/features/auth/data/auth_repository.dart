import 'package:praktikum_mobile/features/auth/models/auth_user.dart';

abstract class AuthRepository {
  bool get usesServer;

  Future<AuthUser> login({required String email, required String password});

  Future<AuthUser> register({
    required String name,
    required String email,
    required String password,
  });

  Future<AuthUser?> restore();

  Future<void> logout();
}

class LocalAuthRepository implements AuthRepository {
  const LocalAuthRepository();

  @override
  bool get usesServer => false;

  @override
  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    final local = email.trim().split('@').first.split('.').first;
    final name = local.isEmpty
        ? 'Kamu'
        : local[0].toUpperCase() + local.substring(1);
    return AuthUser(name: name, email: email.trim());
  }

  @override
  Future<AuthUser> register({
    required String name,
    required String email,
    required String password,
  }) async => AuthUser(name: name.trim(), email: email.trim());

  @override
  Future<AuthUser?> restore() async => null;

  @override
  Future<void> logout() async {}
}
