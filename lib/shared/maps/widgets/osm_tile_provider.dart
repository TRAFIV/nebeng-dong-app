import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';

import 'package:praktikum_mobile/shared/maps/services/open_map_service.dart';

NetworkTileProvider createOsmTileProvider() => NetworkTileProvider(
  headers: <String, String>{if (!kIsWeb) 'User-Agent': MapConfig.userAgent},
);
