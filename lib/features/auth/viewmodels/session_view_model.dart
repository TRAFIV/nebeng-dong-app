import 'package:praktikum_mobile/core/view_model.dart';
import 'package:praktikum_mobile/features/auth/data/auth_repository.dart';

class SessionViewModel extends ViewModel {
  SessionViewModel({required this.repository});

  final AuthRepository repository;

  bool _loggingOut = false;
  bool get loggingOut => _loggingOut;

  Future<void> logout() async {
    if (isDisposed || _loggingOut) return;
    _loggingOut = true;
    publish();
    try {
      await repository.logout();
    } finally {
      _loggingOut = false;
      publish();
    }
  }
}
