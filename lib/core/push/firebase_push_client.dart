import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:praktikum_mobile/core/push/push_client.dart';

/// [PushClient] lewat Firebase Cloud Messaging.
///
/// Saat aplikasi di latar belakang/tertutup, Android sendiri yang menampilkan
/// notifikasi FCM. Saat aplikasi terbuka, FCM tidak menampilkan apa pun, jadi
/// notifikasi ditampilkan ulang lewat `flutter_local_notifications`.
class FirebasePushClient implements PushClient {
  FirebasePushClient._(this._messaging, this._local);

  /// Harus sama dengan `channel_id` di server dan meta-data di manifest.
  static const channelId = 'nebeng_dong';

  final FirebaseMessaging _messaging;
  final FlutterLocalNotificationsPlugin _local;
  final _opened = StreamController<PushMessage>.broadcast();
  final _received = StreamController<PushMessage>.broadcast();
  final List<StreamSubscription<Object?>> _subscriptions = [];
  PushMessage? _launchMessage;

  /// Menyalakan Firebase. `null` bila bukan Android atau `google-services.json`
  /// belum dipasang, sehingga aplikasi tetap jalan tanpa notifikasi.
  static Future<FirebasePushClient?> tryStart() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      await Firebase.initializeApp();
    } on Object catch (error) {
      debugPrint('Notifikasi nonaktif: Firebase belum siap ($error).');
      return null;
    }
    final client = FirebasePushClient._(
      FirebaseMessaging.instance,
      FlutterLocalNotificationsPlugin(),
    );
    await client._initialize();
    return client;
  }

  Future<void> _initialize() async {
    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (response) {
        final message = PushMessage.fromPayload(response.payload);
        if (message != null) _opened.add(message);
      },
    );
    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            channelId,
            'Nebeng Dong',
            description: 'Kabar pesanan, ongkos, dan perjalanan',
            importance: Importance.high,
          ),
        );

    _subscriptions
      ..add(FirebaseMessaging.onMessage.listen(_showWhileOpen))
      ..add(
        FirebaseMessaging.onMessageOpenedApp.listen((remote) {
          final message = PushMessage.fromData(remote.data);
          if (message != null) _opened.add(message);
        }),
      );

    final initial = await _messaging.getInitialMessage();
    _launchMessage = initial == null
        ? null
        : PushMessage.fromData(initial.data);
    if (_launchMessage == null) {
      final launch = await _local.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        _launchMessage = PushMessage.fromPayload(
          launch!.notificationResponse?.payload,
        );
      }
    }
  }

  Future<void> _showWhileOpen(RemoteMessage remote) async {
    final message = PushMessage.fromData(remote.data);
    if (message != null) _received.add(message);
    final notification = remote.notification;
    if (notification == null) return;
    await _local.show(
      // ID notifikasi Android harus muat 32 bit.
      id: (remote.messageId ?? '${remote.sentTime}').hashCode & 0x7fffffff,
      title: notification.title,
      body: notification.body,
      payload: message?.toPayload(),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          'Nebeng Dong',
          channelDescription: 'Kabar pesanan, ongkos, dan perjalanan',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }

  @override
  Future<String?> enable() async {
    final settings = await _messaging.requestPermission();
    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      return null;
    }
    // Server mengirim ke token FCM klasik (`message.token`, FCM HTTP v1).
    // `register()` yang baru memberi Installation ID untuk mode kirim lain,
    // jadi API token lama tetap dipakai sampai server ikut diganti.
    // ignore: deprecated_member_use
    return _messaging.getToken();
  }

  @override
  // ignore: deprecated_member_use
  Stream<String> get tokenRefreshes => _messaging.onTokenRefresh;

  @override
  Stream<PushMessage> get opened => _opened.stream;

  @override
  Stream<PushMessage> get received => _received.stream;

  @override
  Future<PushMessage?> takeLaunchMessage() async {
    final message = _launchMessage;
    _launchMessage = null;
    return message;
  }

  @override
  // ignore: deprecated_member_use
  Future<void> disable() => _messaging.deleteToken();
}
