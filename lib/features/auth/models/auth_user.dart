class AuthUser {
  const AuthUser({required this.name, this.id, this.email});

  final String name;
  final String? id;
  final String? email;

  String get firstName {
    final first = name.trim().split(RegExp(r'\s+')).first;
    return first.isEmpty ? 'Kamu' : first;
  }
}
