import 'dart:async';
import 'dart:ui' show Color;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';

/// الإشعارات: الاشتراك في مواضيع Firebase، وعرض الإشعار والتطبيق مفتوح،
/// وفتح صفحة الجهة عند الضغط على الإشعار.
class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  static const _followKey = 'followed_donors';
  static const _allKey = 'follow_all';
  static const _channel = AndroidNotificationChannel(
    'grants',
    'إعلانات المنح',
    description: 'تنبيه عند فتح الجهات المانحة باب التقديم',
    importance: Importance.high,
  );

  bool available = false;
  final followed = ValueNotifier<Set<String>>({});
  final followAll = ValueNotifier<bool>(true);

  /// معرّف الجهة التي ضغط المستخدم على إشعارها.
  final openDonor = StreamController<String>.broadcast();
  String? initialDonorId;

  final _local = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    followed.value = (prefs.getStringList(_followKey) ?? []).toSet();
    followAll.value = prefs.getBool(_allKey) ?? true;
    try {
      await Firebase.initializeApp();
      FlutterError.onError =
          FirebaseCrashlytics.instance.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (e, s) {
        FirebaseCrashlytics.instance.recordError(e, s, fatal: true);
        return true;
      };

      await _local.initialize(
        const InitializationSettings(
          android: AndroidInitializationSettings('ic_notification'),
          iOS: DarwinInitializationSettings(),
        ),
        onDidReceiveNotificationResponse: (r) {
          if (r.payload != null) openDonor.add(r.payload!);
        },
      );
      await _local
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(_channel);

      final fm = FirebaseMessaging.instance;
      await fm.requestPermission(alert: true, badge: true, sound: true);
      // آيفون يعرض الإشعار بنفسه والتطبيق مفتوح.
      await fm.setForegroundNotificationPresentationOptions(
          alert: true, badge: true, sound: true);
      // أندرويد: نعرضه يدوياً والتطبيق مفتوح.
      FirebaseMessaging.onMessage.listen(_showForeground);
      FirebaseMessaging.onMessageOpenedApp.listen((m) {
        final id = m.data['donor_id'] as String?;
        if (id != null) openDonor.add(id);
      });
      final initial = await fm.getInitialMessage();
      initialDonorId = initial?.data['donor_id'] as String?;

      available = true;
      if (followAll.value) await fm.subscribeToTopic(AppConfig.allTopic);
      for (final id in followed.value) {
        await fm.subscribeToTopic(AppConfig.donorTopic(id));
      }
    } catch (e) {
      debugPrint('Firebase غير مهيأ بعد: $e');
    }
  }

  void _showForeground(RemoteMessage m) {
    final n = m.notification;
    if (n == null || defaultTargetPlatform != TargetPlatform.android) return;
    _local.show(
      n.hashCode,
      n.title,
      n.body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: 'ic_notification',
          color: const Color(0xFF0B8F7A),
          styleInformation: BigTextStyleInformation(n.body ?? ''),
        ),
      ),
      payload: m.data['donor_id'] as String?,
    );
  }

  Future<void> subscribe(String topic) async {
    if (available) await FirebaseMessaging.instance.subscribeToTopic(topic);
  }

  Future<void> unsubscribe(String topic) async {
    if (available) await FirebaseMessaging.instance.unsubscribeFromTopic(topic);
  }

  Future<void> setFollowAll(bool value) async {
    followAll.value = value;
    (await SharedPreferences.getInstance()).setBool(_allKey, value);
    if (!available) return;
    final fm = FirebaseMessaging.instance;
    value
        ? await fm.subscribeToTopic(AppConfig.allTopic)
        : await fm.unsubscribeFromTopic(AppConfig.allTopic);
  }

  Future<void> toggle(String donorId) async {
    final set = {...followed.value};
    final on = !set.contains(donorId);
    on ? set.add(donorId) : set.remove(donorId);
    followed.value = set;
    (await SharedPreferences.getInstance())
        .setStringList(_followKey, set.toList());
    if (!available) return;
    final topic = AppConfig.donorTopic(donorId);
    final fm = FirebaseMessaging.instance;
    on ? await fm.subscribeToTopic(topic) : await fm.unsubscribeFromTopic(topic);
  }
}
