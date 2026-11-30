import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../routes.dart';

/// Fungsi murni untuk mengubah data payload FCM menjadi rute GoRouter.
String routeFromMessage(Map<String, dynamic> data) {
  final raw = data['route']?.toString().trim() ?? '';
  if (raw.isEmpty) return AppRoutes.home;
  return raw.startsWith('/') ? raw : '/$raw';
}

/// Memotong token agar tidak pernah tampil atau tercetak penuh di UI/log.
String maskToken(String? token) {
  if (token == null || token.isEmpty) return '-';
  if (token.length <= 12) return '***';
  return '${token.substring(0, 12)}...';
}

/// Handler background wajib top-level (berjalan di isolate terpisah,
/// tidak boleh mengakses BuildContext atau Riverpod).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Catat ringan saja jika diperlukan; navigasi ditangani saat banner diklik.
}

void registerBackgroundHandler() {
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
}

class PushService {
  PushService({FlutterLocalNotificationsPlugin? localPlugin})
      : _local = localPlugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _local;
  String? pendingDeepLink;
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onOpenedSub;

  Future<bool> requestNotificationPermission() async {
    // Di Android 13+ dan iOS, izin notifikasi wajib diminta saat runtime.
    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      announcement: false,
      carPlay: false,
      criticalAlert: false,
    );
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  Future<void> initLocalNotifications({
    void Function(String route)? onSelectRoute,
  }) async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _local.initialize(
      settings: const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload == null || payload.isEmpty) return;
        pendingDeepLink = payload;
        onSelectRoute?.call(payload);
      },
    );
  }

  Future<String?> initFcmToken({
    required Future<void> Function(String token) onToken,
    String topic = 'pengumuman-kampus',
  }) async {
    // Pantau registrasi & rotasi token via onRegistered (pengganti getToken/onTokenRefresh
    // pada firebase_messaging 17+) agar backend tidak menyimpan token basi.
    final completer = Completer<String?>();
    await _tokenRefreshSub?.cancel();
    _tokenRefreshSub = FirebaseMessaging.instance.onRegistered.listen((token) async {
      if (!completer.isCompleted) {
        completer.complete(token);
      }
      await onToken(token);
    });

    await FirebaseMessaging.instance.register();
    await FirebaseMessaging.instance.subscribeToTopic(topic);

    return completer.future.timeout(
      const Duration(seconds: 5),
      onTimeout: () => null,
    );
  }

  Future<void> showForegroundBanner({
    required int id,
    required String title,
    required String body,
    required String route,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'pengumuman',
      'Pengumuman Kampus',
      importance: Importance.high,
      priority: Priority.high,
    );
    await _local.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      ),
      payload: route,
    );
  }

  void listenForeground(void Function(String route) go) {
    _onMessageSub?.cancel();
    _onMessageSub = FirebaseMessaging.onMessage.listen((message) async {
      final route = routeFromMessage(message.data);
      await showForegroundBanner(
        id: message.hashCode,
        title: message.notification?.title ?? 'Pengumuman',
        body: message.notification?.body ?? '',
        route: route,
      );
    });

    _onOpenedSub?.cancel();
    _onOpenedSub = FirebaseMessaging.onMessageOpenedApp.listen((message) {
      go(routeFromMessage(message.data));
    });
  }

  Future<void> handleTerminated(void Function(String route) go) async {
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) {
      go(routeFromMessage(initial.data));
      return;
    }
    if (pendingDeepLink != null) {
      final target = pendingDeepLink!;
      pendingDeepLink = null;
      go(target);
    }
  }

  Future<void> subscribeTopic(String topic) =>
      FirebaseMessaging.instance.subscribeToTopic(topic);

  Future<void> unsubscribeTopic(String topic) =>
      FirebaseMessaging.instance.unsubscribeFromTopic(topic);

  Future<void> dispose() async {
    await _tokenRefreshSub?.cancel();
    await _onMessageSub?.cancel();
    await _onOpenedSub?.cancel();
  }
}
