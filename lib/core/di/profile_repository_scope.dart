import 'package:flutter/widgets.dart';

import 'api_client_scope.dart';

import 'package:praktikum_mobile/core/network/api_client.dart';
import 'package:praktikum_mobile/features/reputation/data/profile_repository.dart';
import 'package:praktikum_mobile/features/reputation/data/remote_profile_repository.dart';

class ProfileRepositoryProvider extends StatefulWidget {
  const ProfileRepositoryProvider({super.key, required this.child});
  final Widget child;
  @override
  State<ProfileRepositoryProvider> createState() =>
      _ProfileRepositoryProviderState();
}

class _ProfileRepositoryProviderState extends State<ProfileRepositoryProvider> {
  ApiClient? _api;
  ProfileRepository _repository = const LocalProfileRepository();
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final api = ApiClientScope.maybeOf(context);
    if (api != _api) {
      _api = api;
      _repository = api == null
          ? const LocalProfileRepository()
          : RemoteProfileRepository(api);
    }
  }

  @override
  Widget build(BuildContext context) =>
      ProfileRepositoryScope(repository: _repository, child: widget.child);
}

class ProfileRepositoryScope extends InheritedWidget {
  const ProfileRepositoryScope({
    super.key,
    required this.repository,
    required super.child,
  });
  final ProfileRepository repository;
  static ProfileRepository? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<ProfileRepositoryScope>()
      ?.repository;
  @override
  bool updateShouldNotify(ProfileRepositoryScope oldWidget) =>
      repository != oldWidget.repository;
}
