import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:praktikum_mobile/core/push/push_client.dart';
import 'package:praktikum_mobile/main.dart';

import '../../support/fake_push.dart';
import '../../support/map_test_support.dart';

void main() {
  testWidgets('Notifikasi: token didaftarkan saat masuk, ketukan membuka tab, '
      'dan token dilepas saat Keluar', (tester) async {
    final client = FakePushClient();
    final devices = FakeDeviceRepository();
    await pumpTestWidget(
      tester,
      NebengDongApp(pushClient: client, deviceRepository: devices),
    );
    await tester.pumpAndSettle();
    expect(devices.registered, isEmpty);

    await tester.tap(find.text('Masuk cepat (Dev)'));
    await tester.pumpAndSettle();
    expect(devices.registered, ['token-hp-1']);

    client.tap(const PushMessage(type: 'booking', id: 1));
    await tester.pumpAndSettle();
    final navigation = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(navigation.selectedIndex, 1);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profil'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Keluar'));
    await tester.pumpAndSettle();

    expect(devices.unregistered, ['token-hp-1']);
    expect(client.disabled, isTrue);
    expect(find.text('Gas Masuk!'), findsOneWidget);
  });
}
