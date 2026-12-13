import 'package:flutter/foundation.dart';

import 'package:praktikum_mobile/core/network/api_exception.dart';
import 'package:praktikum_mobile/core/view_model.dart';
import 'package:praktikum_mobile/features/auth/data/auth_repository.dart';
import 'package:praktikum_mobile/features/auth/models/auth_user.dart';
import 'package:praktikum_mobile/features/auth/utils/campus_email.dart';
import 'package:praktikum_mobile/shared/utils/validators.dart';

/// Pendaftaran penumpang (FR-17); yang berhasil langsung masuk.
class RegisterViewModel extends ViewModel {
  RegisterViewModel({this.repository = const LocalAuthRepository()});

  final AuthRepository repository;

  bool _submitting = false;
  bool _passwordVisible = false;
  String? _errorMessage;

  bool get submitting => _submitting;
  bool get passwordVisible => _passwordVisible;

  /// Penolakan dari server (mis. email sudah terdaftar) atau masalah koneksi.
  String? get errorMessage => _errorMessage;

  void togglePassword() {
    _passwordVisible = !_passwordVisible;
    publish();
  }

  String? validateName(String? value) =>
      Validators.minLength(value, 3, fieldName: 'Nama');

  String? validateEmail(String? value) => validateStudentEmail(value);

  String? validatePassword(String? value) =>
      Validators.password(value) ??
      (value!.length > 72 ? 'Password maksimal 72 karakter' : null);

  /// `null` bila isian tidak sah atau server menolak ([errorMessage] terisi).
  Future<AuthUser?> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (isDisposed ||
        _submitting ||
        validateName(name) != null ||
        validateEmail(email) != null ||
        validatePassword(password) != null) {
      return null;
    }
    _submitting = true;
    _errorMessage = null;
    publish();
    try {
      return await repository.register(
        name: name.trim(),
        email: email.trim(),
        password: password,
      );
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return null;
    } catch (error) {
      debugPrint('Pendaftaran gagal: $error');
      _errorMessage = 'Belum bisa mendaftar. Coba lagi sebentar ya.';
      return null;
    } finally {
      _submitting = false;
      publish();
    }
  }
}
