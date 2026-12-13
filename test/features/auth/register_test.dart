import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:praktikum_mobile/core/network/api_client.dart';
import 'package:praktikum_mobile/core/network/token_store.dart';
import 'package:praktikum_mobile/features/auth/data/remote_auth_repository.dart';
import 'package:praktikum_mobile/features/auth/viewmodels/register_view_model.dart';
import 'package:praktikum_mobile/main.dart';

import '../../support/map_test_support.dart';

http.Response _json(Object body, int status) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

/// Server tiruan: "lama@…" sudah terdaftar, lainnya berhasil dengan token "t-9".
RemoteAuthRepository _repository(TokenStore tokens, List<Map> sent) =>
    RemoteAuthRepository(
      ApiClient(
        baseUrl: Uri.parse('https://server.test/api/v1'),
        tokenStore: tokens,
        client: MockClient((request) async {
          expect(request.url.path, '/api/v1/auth/register');
          final body = jsonDecode(request.body) as Map;
          sent.add(body);
          if ('${body['email']}'.startsWith('lama@')) {
            const taken = 'Email ini sudah terdaftar. Masuk saja, ya.';
            return _json({
              'message': taken,
              'errors': {
                'email': [taken],
              },
            }, 422);
          }
          return _json({
            'data': {
              'token': 't-9',
              'user': {'id': 9, 'name': body['name'], 'email': body['email']},
            },
          }, 201);
        }),
      ),
      tokens,
    );

void main() {
  test('Isian daftar: nama, email mahasiswa, dan panjang password', () {
    final vm = RegisterViewModel();
    addTearDown(vm.dispose);
    expect(vm.validateName('Si'), 'Nama minimal 3 karakter');
    expect(vm.validateName('Siti Rahma'), isNull);
    expect(vm.validateEmail('Siti@Student.unand.ac.id'), isNull);
    for (final wrong in [
      'siti@gmail.com',
      'siti@unand.ac.id',
      'siti@xstudent.unand.ac.id',
    ]) {
      expect(vm.validateEmail(wrong), contains('@student.unand.ac.id'));
    }
    expect(vm.validatePassword('pendek'), 'Password minimal 8 karakter');
    expect(vm.validatePassword('a' * 73), 'Password maksimal 72 karakter');
    expect(vm.validatePassword('rahasia123'), isNull);
  });

  test('Daftar berhasil menyimpan token; isian salah tidak dikirim', () async {
    final tokens = MemoryTokenStore();
    final sent = <Map>[];
    final vm = RegisterViewModel(repository: _repository(tokens, sent));
    addTearDown(vm.dispose);

    expect(
      await vm.register(
        name: 'Siti',
        email: 'siti@gmail.com',
        password: 'rahasia123',
      ),
      isNull,
    );
    expect(sent, isEmpty);

    final user = await vm.register(
      name: ' Siti Rahma ',
      email: ' siti@student.unand.ac.id ',
      password: 'rahasia123',
    );
    expect(user?.firstName, 'Siti');
    expect(sent.single, {
      'name': 'Siti Rahma',
      'email': 'siti@student.unand.ac.id',
      'password': 'rahasia123',
    });
    expect(await tokens.read(), 't-9');
  });

  test('Email yang sudah dipakai: pesan server tampil, tidak masuk', () async {
    final tokens = MemoryTokenStore();
    final vm = RegisterViewModel(repository: _repository(tokens, []));
    addTearDown(vm.dispose);
    final user = await vm.register(
      name: 'Siti',
      email: 'lama@student.unand.ac.id',
      password: 'rahasia123',
    );
    expect(user, isNull);
    expect(vm.errorMessage, 'Email ini sudah terdaftar. Masuk saja, ya.');
    expect(vm.submitting, isFalse);
    expect(await tokens.read(), isNull);
  });

  testWidgets('Dari Login ke Daftar, lalu langsung masuk ke Cari', (
    tester,
  ) async {
    await pumpTestWidget(tester, const NebengDongApp());
    await tester.pumpAndSettle();

    Future<void> tapText(String text) async {
      await tester.ensureVisible(find.text(text));
      await tester.pumpAndSettle();
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    // Bolak-balik: "Masuk saja" kembali ke Login.
    await tapText('Daftar dulu, yuk');
    expect(find.text('Bikin akun dulu, yuk!'), findsOneWidget);
    await tapText('Masuk saja');
    expect(find.text('Gas Masuk!'), findsOneWidget);
    await tapText('Daftar dulu, yuk');

    await tapText('Daftar Sekarang!');
    expect(find.text('Nama wajib diisi'), findsOneWidget);
    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Siti Rahma');
    await tester.enterText(fields.at(1), 'siti@student.unand.ac.id');
    await tester.enterText(fields.at(2), 'rahasia123');
    EditableText password() => tester.widget(
      find.descendant(of: fields.at(2), matching: find.byType(EditableText)),
    );
    expect(password().obscureText, isTrue);
    await tester.tap(find.byTooltip('Lihat password'));
    await tester.pumpAndSettle();
    expect(password().obscureText, isFalse);

    await tapText('Daftar Sekarang!');
    expect(find.text('Hai, Siti!'), findsOneWidget);
    expect(find.textContaining('Akunmu sudah jadi'), findsOneWidget);
    expect(
      tester.state<NavigatorState>(find.byType(Navigator).first).canPop(),
      isFalse,
    );
  });
}
