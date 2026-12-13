import 'package:praktikum_mobile/core/view_model.dart';

/// Tab penumpang yang tampil di navigasi bawah, urut sesuai navbar.
enum PassengerTab { cari, pesanan, ongkos, profil }

/// State shell penumpang: tab yang sedang aktif.
///
/// Dipilih lewat navbar, geser halaman, atau `PassengerShellScope.openTab`.
class PassengerShellViewModel extends ViewModel {
  PassengerShellViewModel({PassengerTab initialTab = PassengerTab.cari})
    : _selectedTab = initialTab;

  PassengerTab _selectedTab;

  PassengerTab get selectedTab => _selectedTab;

  void select(PassengerTab tab) {
    if (tab == _selectedTab) return;
    _selectedTab = tab;
    publish();
  }

  final Map<PassengerTab, int> _generations = {};

  /// Naik setiap kali isi tab perlu dimuat ulang dari server.
  int generationOf(PassengerTab tab) => _generations[tab] ?? 0;

  /// Tab tujuan notifikasi berdasarkan `type` FCM (kontrak API bagian 5).
  static PassengerTab? tabForPush(String type) => switch (type) {
    'booking' => PassengerTab.pesanan,
    'cost_share' => PassengerTab.ongkos,
    'trip' || 'summary' => PassengerTab.profil,
    _ => null,
  };

  /// Notifikasi diketuk: buka tabnya dan muat ulang isinya.
  /// Mengembalikan `false` untuk jenis notifikasi yang tidak dikenal.
  bool openForPush(String type) {
    final tab = tabForPush(type);
    if (tab == null) return false;
    _selectedTab = tab;
    refresh(_serverTabs);
    return true;
  }

  /// Tab yang isinya saling terkait di server: pesanan selesai juga mengubah
  /// ongkos dan perjalanan, jadi ketiganya dimuat ulang bersama.
  static const _serverTabs = [
    PassengerTab.pesanan,
    PassengerTab.ongkos,
    PassengerTab.profil,
  ];

  /// Muat ulang isi [tabs] dari server; yang belum pernah dibuka tidak terpengaruh.
  void refresh(Iterable<PassengerTab> tabs) {
    for (final tab in tabs) {
      _generations[tab] = generationOf(tab) + 1;
    }
    publish();
  }
}
