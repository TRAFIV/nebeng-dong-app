import 'package:praktikum_mobile/shared/utils/validators.dart';

const campusEmailDomain = 'unand.ac.id';

const studentEmailDomain = 'student.$campusEmailDomain';

final _campusPattern = RegExp(
  '^[^@\\s]+@([a-z0-9-]+\\.)*${RegExp.escape(campusEmailDomain)}\$',
  caseSensitive: false,
);

String? validateCampusEmail(String? value) {
  final invalid = Validators.email(value);
  if (invalid != null) return invalid;
  return _campusPattern.hasMatch(value!.trim())
      ? null
      : 'Pakai email kampus ($campusEmailDomain), ya!';
}

String? validateStudentEmail(String? value) {
  final invalid = Validators.email(value);
  if (invalid != null) return invalid;
  return value!.trim().toLowerCase().endsWith('@$studentEmailDomain')
      ? null
      : 'Pakai email mahasiswa (@$studentEmailDomain), ya!';
}
