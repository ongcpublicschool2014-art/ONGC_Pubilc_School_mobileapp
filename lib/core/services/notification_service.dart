import 'dart:io';

import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Shows a notice on the phone. Tests keep them in a list.
typedef NoticeShower = Future<void> Function(int id, String title, String body);

/// The phone's notifications, as in the parent app: local ones only
/// (awesome_notifications, no Firebase; docs/DRIVER_APP_DESIGN.md decision 9).
/// What the office decided reaches the phone with the next fetch (the app
/// open, or the background task every 15 minutes) and shows as a notice.
class CrewNotifications {
  CrewNotifications._();

  static const channel = 'crew_decisions';
  static bool _ready = false;

  static bool get _android => !kIsWeb && Platform.isAndroid;

  static Future<void> init() async {
    if (_ready || !_android) return;
    try {
      await AwesomeNotifications().initialize(null, [
        NotificationChannel(
          channelKey: channel,
          channelName: 'Office decisions',
          channelDescription: 'Leave, expenses, fuel, service and alternate vehicles the office decided; trips changed',
          importance: NotificationImportance.High,
          channelShowBadge: true,
          defaultColor: const Color(0xFF0F6B63),
          ledColor: const Color(0xFF0F6B63),
        ),
      ]);
      _ready = true;
    } catch (_) {}
  }

  /// Android 13 and later ask once.
  static Future<void> askPermission() async {
    if (!_ready) return;
    try {
      if (!await AwesomeNotifications().isNotificationAllowed()) {
        await AwesomeNotifications().requestPermissionToSendNotifications();
      }
    } catch (_) {}
  }

  static Future<void> show(int id, String title, String body) async {
    await init();
    if (!_ready) return;
    try {
      await AwesomeNotifications().createNotification(
        content: NotificationContent(
          id: id,
          channelKey: channel,
          title: title,
          body: body,
          category: NotificationCategory.Status,
          notificationLayout: NotificationLayout.BigText,
        ),
      );
    } catch (_) {}
  }
}
