import 'package:flutter/foundation.dart';

import 'package:praktikum_mobile/core/network/api_exception.dart';
import 'package:praktikum_mobile/core/view_model.dart';
import 'package:praktikum_mobile/features/auth/data/auth_repository.dart';
import 'package:praktikum_mobile/features/auth/models/auth_user.dart';
import 'package:praktikum_mobile/features/auth/utils/campus_email.dart';
import 'package:praktikum_mobile/shared/utils/validators.dart';

const _devEmail = String.fromEnvironment('DEV_EMAIL');
const _devPassword = String.fromEnvironment('DEV_PASSWORD');

class LoginViewModel extends ViewModel {
  LoginViewModel({this.repository = const LocalAuthRepository()});

  final AuthRepository repository;

  bool _submitting = false;
  bool _restoring = false;
  String? _errorMessage;

  bool get submitting => _submitting;

  bool get restoring => _restoring;
  bool get busy => _submitting || _restoring;

  String? get errorMessage => _errorMessage;

  String? validateEmail(String? value) => validateCampusEmail(value);

  String? validatePassword(String? value) => Validators.password(value);

  Future<AuthUser?> login({
    required String email,
    required String password,
  }) async {
    if (isDisposed ||
        busy ||
        validateEmail(email) != null ||
        validatePassword(password) != null) {
      return null;
    }
    return _attempt(() => repository.login(email: email, password: password));
  }

  bool get canDevLogin =>
      kDebugMode && (!repository.usesServer || _devEmail.isNotEmpty);

  Future<AuthUser?> devLogin() async {
    if (isDisposed || busy || !canDevLogin) return null;
    if (!repository.usesServer) return const AuthUser(name: 'Mikail');
    return _attempt(
      () => repository.login(email: _devEmail, password: _devPassword),
    );
  }

  Future<AuthUser?> restoreSession() async {
    if (isDisposed || busy || !repository.usesServer) return null;
    _restoring = true;
    publish();
    try {
      return await repository.restore();
    } catch (error) {
      debugPrint('Sesi tersimpan tidak bisa dipulihkan: $error');
      return null;
    } finally {
      _restoring = false;
      publish();
    }
  }

  Future<AuthUser?> _attempt(Future<AuthUser> Function() action) async {
    _submitting = true;
    _errorMessage = null;
    publish();
    try {
      return await action();
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return null;
    } catch (error) {
      debugPrint('Login gagal: $error');
      _errorMessage = 'Belum bisa masuk. Coba lagi sebentar ya.';
      return null;
    } finally {
      _submitting = false;
      publish();
    }
  }
}
