import 'package:flutter_test/flutter_test.dart';
import 'package:praktikum_mobile/core/push/push_client.dart';
import 'package:praktikum_mobile/shared/viewmodels/passenger_shell_view_model.dart';
import 'package:praktikum_mobile/shared/viewmodels/push_registration_view_model.dart';

import '../../support/fake_push.dart';

void main() {
  late FakePushClient client;
  late FakeDeviceRepository devices;
  late PushRegistrationViewModel viewModel;

  setUp(() {
    client = FakePushClient();
    devices = FakeDeviceRepository();
    viewModel = PushRegistrationViewModel(client: client, devices: devices);
  });

  tearDown(() => viewModel.dispose());

  test('Setelah masuk, token HP dikirim ke server sekali saja', () async {
    await viewModel.start();
    await viewModel.start();
    expect(devices.registered, ['token-hp-1']);
    expect(viewModel.registeredToken, 'token-hp-1');
    expect(client.enableCalls, 1);
  });

  test('Token baru dari FCM ikut didaftarkan', () async {
    await viewModel.start();
    client.refreshToken('token-hp-2');
    await pumpEventQueue();
    expect(devices.registered, ['token-hp-1', 'token-hp-2']);
    expect(viewModel.registeredToken, 'token-hp-2');
  });

  test('Izin ditolak: tidak ada yang dikirim ke server', () async {
    client.token = null;
    await viewModel.start();
    expect(devices.registered, isEmpty);
    expect(viewModel.registeredToken, isNull);
  });

  test('Server gagal: aplikasi tetap jalan dan error dicatat', () async {
    devices.registerError = Exception('server mati');
    await viewModel.start();
    expect(viewModel.registeredToken, isNull);
    expect(viewModel.error, contains('server mati'));
  });

  test('Notifikasi diketuk disimpan sampai diambil, sekali pakai', () async {
    await viewModel.start();
    client.tap(const PushMessage(type: 'booking', id: 4));
    await pumpEventQueue();
    expect(
      viewModel.takePendingMessage(),
      const PushMessage(type: 'booking', id: 4),
    );
    expect(viewModel.takePendingMessage(), isNull);
  });

  test('Notifikasi yang membuka aplikasi tertutup ikut diteruskan', () async {
    client.launchMessage = const PushMessage(type: 'cost_share', id: 9);
    await viewModel.start();
    expect(viewModel.pendingMessage?.type, 'cost_share');
  });

  test('Keluar: token dilepas dari akun dan dihapus dari HP', () async {
    await viewModel.start();
    await viewModel.stop();
    expect(devices.unregistered, ['token-hp-1']);
    expect(client.disabled, isTrue);
    expect(viewModel.registeredToken, isNull);

    // Setelah berhenti, ketukan lama tidak diteruskan lagi.
    client.tap(const PushMessage(type: 'booking'));
    await pumpEventQueue();
    expect(viewModel.pendingMessage, isNull);
  });

  test('Jenis notifikasi menentukan tab dan memicu muat ulang', () {
    final shell = PassengerShellViewModel();
    expect(shell.openForPush('booking'), isTrue);
    expect(shell.selectedTab, PassengerTab.pesanan);
    expect(shell.generationOf(PassengerTab.pesanan), 1);
    // Satu kejadian di server bisa mengubah tiga modul, jadi semua dimuat ulang.
    expect(shell.generationOf(PassengerTab.ongkos), 1);
    expect(shell.generationOf(PassengerTab.profil), 1);
    expect(shell.generationOf(PassengerTab.cari), 0);
    expect(shell.openForPush('cost_share'), isTrue);
    expect(shell.selectedTab, PassengerTab.ongkos);
    expect(PassengerShellViewModel.tabForPush('trip'), PassengerTab.profil);
    expect(PassengerShellViewModel.tabForPush('summary'), PassengerTab.profil);
    expect(shell.openForPush('promo'), isFalse);
    expect(shell.selectedTab, PassengerTab.ongkos);
    shell.dispose();
  });
}
