/// Notifikasi yang diketuk penumpang: jenis data dan ID-nya di server.
///
/// FCM hanya membawa `{type, id}`; isi lengkapnya selalu diambil ulang dari
/// REST server kita (kontrak API bagian 5).
class PushMessage {
  const PushMessage({required this.type, this.id});

  /// `booking`, `cost_share`, `trip`, atau `summary`.
  final String type;
  final int? id;

  /// Membaca data FCM / payload notifikasi lokal; `null` bila tidak dikenal.
  static PushMessage? fromData(Map<String, Object?> data) {
    final type = data['type'];
    if (type is! String || type.isEmpty) return null;
    final rawId = data['id'];
    final id = rawId is int ? rawId : int.tryParse('${rawId ?? ''}');
    return PushMessage(type: type, id: id);
  }

  /// Bentuk teks untuk payload notifikasi lokal, mis. `booking:12`.
  String toPayload() => id == null ? type : '$type:$id';

  static PushMessage? fromPayload(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    final parts = payload.split(':');
    return fromData({
      'type': parts.first,
      'id': parts.length > 1 ? parts[1] : null,
    });
  }

  @override
  bool operator ==(Object other) =>
      other is PushMessage && other.type == type && other.id == id;

  @override
  int get hashCode => Object.hash(type, id);

  @override
  String toString() => 'PushMessage($type, $id)';
}

/// Saluran notifikasi HP (FCM di Android). Data tetap di server kita.
abstract interface class PushClient {
  /// Minta izin notifikasi lalu kembalikan token HP; `null` bila ditolak
  /// atau layanan tidak tersedia.
  Future<String?> enable();

  /// Token baru saat FCM menggantinya.
  Stream<String> get tokenRefreshes;

  /// Notifikasi yang diketuk saat aplikasi terbuka atau di latar belakang.
  Stream<PushMessage> get opened;

  /// Notifikasi masuk saat aplikasi sedang terbuka (belum tentu diketuk).
  Stream<PushMessage> get received;

  /// Notifikasi yang membuka aplikasi dari keadaan tertutup (sekali pakai).
  Future<PushMessage?> takeLaunchMessage();

  /// Hapus token HP ini agar tidak menerima notifikasi lagi (saat Keluar).
  Future<void> disable();
}
