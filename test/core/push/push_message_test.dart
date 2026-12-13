import 'package:flutter_test/flutter_test.dart';
import 'package:praktikum_mobile/core/push/push_client.dart';

void main() {
  test('Data FCM dibaca jadi jenis dan ID; id teks diubah ke angka', () {
    expect(
      PushMessage.fromData({'type': 'booking', 'id': '12'}),
      const PushMessage(type: 'booking', id: 12),
    );
    expect(
      PushMessage.fromData({'type': 'summary'}),
      const PushMessage(type: 'summary'),
    );
    expect(PushMessage.fromData({'id': '3'}), isNull);
    expect(PushMessage.fromData({'type': ''}), isNull);
  });

  test('Payload notifikasi lokal bolak-balik tanpa kehilangan data', () {
    const message = PushMessage(type: 'cost_share', id: 7);
    expect(message.toPayload(), 'cost_share:7');
    expect(PushMessage.fromPayload(message.toPayload()), message);
    expect(PushMessage.fromPayload('trip'), const PushMessage(type: 'trip'));
    expect(PushMessage.fromPayload(null), isNull);
    expect(PushMessage.fromPayload(''), isNull);
  });
}
