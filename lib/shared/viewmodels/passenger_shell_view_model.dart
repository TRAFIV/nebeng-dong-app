import 'package:praktikum_mobile/core/view_model.dart';

enum PassengerTab { cari, pesanan, ongkos, profil }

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

  int generationOf(PassengerTab tab) => _generations[tab] ?? 0;

  static PassengerTab? tabForPush(String type) => switch (type) {
    'booking' => PassengerTab.pesanan,
    'cost_share' => PassengerTab.ongkos,
    'trip' || 'summary' => PassengerTab.profil,
    _ => null,
  };

  bool openForPush(String type) {
    final tab = tabForPush(type);
    if (tab == null) return false;
    _selectedTab = tab;
    refresh(_serverTabs);
    return true;
  }

  static const _serverTabs = [
    PassengerTab.pesanan,
    PassengerTab.ongkos,
    PassengerTab.profil,
  ];

  void refresh(Iterable<PassengerTab> tabs) {
    for (final tab in tabs) {
      _generations[tab] = generationOf(tab) + 1;
    }
    publish();
  }
}
