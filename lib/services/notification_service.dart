import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../models/class_record.dart';
import '../utils/notification_plan.dart';
import 'notification_actions.dart';

/// Notifications on Android. On other systems nothing happens.
class NotificationService {
  static const _icon = '@drawable/ic_stat_bunk';

  static const _question = NotificationDetails(
    android: AndroidNotificationDetails(
      'after_class',
      'After class',
      icon: _icon,
      category: AndroidNotificationCategory.reminder,
      actions: [
        AndroidNotificationAction('attended', 'Went'),
        AndroidNotificationAction('skipped', 'Skipped'),
        AndroidNotificationAction('cancelled', 'Cancelled'),
      ],
    ),
  );

  static const _low = NotificationDetails(
    android: AndroidNotificationDetails(
      'low_attendance',
      'Low attendance',
      icon: _icon,
    ),
  );

  /// The button that was pressed, or null.
  static ClassStatus? statusOf(String? actionId) =>
      ClassStatus.values.asNameMap()[actionId];

  final _plugin = FlutterLocalNotificationsPlugin();

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      defaultTargetPlatform == TargetPlatform.android && !kIsWeb
      ? _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
      : null;

  /// [onOpen] gets the record id when the text of a question is tapped, or an
  /// empty text for a warning. Also if that is what started the app.
  Future<void> start(void Function(String recordId) onOpen) async {
    if (_android == null) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_icon),
      ),
      onDidReceiveNotificationResponse: (response) =>
          onOpen(response.payload ?? ''),
      onDidReceiveBackgroundNotificationResponse: onNotificationButton,
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch != null && launch.didNotificationLaunchApp) {
      onOpen(launch.notificationResponse?.payload ?? '');
    }
  }

  Future<bool> isAllowed() async =>
      await _android?.areNotificationsEnabled() ?? false;

  /// Shows the question of Android if it may still be asked.
  Future<bool> askPermission() async =>
      await _android?.requestNotificationsPermission() ?? false;

  /// Plans [questions]. Ones with the same id are replaced.
  Future<void> plan(List<Question> questions) async {
    if (_android == null) return;
    for (final q in questions) {
      await _plugin.zonedSchedule(
        id: q.id,
        title: '${q.code} just ended',
        body: 'Did you go?',
        payload: q.recordId,
        scheduledDate: tz.TZDateTime.from(q.moment, tz.UTC),
        notificationDetails: _question,
        // Some minutes late is fine, so no permission for exact alarms.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  /// Cancels questions that are neither [planned] nor, by record id, still
  /// asked. Android may show one some minutes after the class ended.
  Future<void> cancelOthers(
    List<Question> planned,
    bool Function(String recordId) isAsked,
  ) async {
    if (_android == null) return;
    final ids = {for (final q in planned) q.id};
    final present = [
      for (final p in await _plugin.pendingNotificationRequests())
        (id: p.id, payload: p.payload),
      for (final shown in await _plugin.getActiveNotifications())
        (id: shown.id, payload: shown.payload),
    ];
    for (final (:id, :payload) in present) {
      if (id == null || payload == null || payload.isEmpty) continue;
      if (!ids.contains(id) && !isAsked(payload)) await _plugin.cancel(id: id);
    }
  }

  Future<void> warn(int subjectId, String title, String text) async {
    if (_android == null) return;
    await _plugin.show(
      id: lowWarningId(subjectId),
      title: title,
      body: text,
      payload: '',
      notificationDetails: _low,
    );
  }

  Future<void> cancelAll() async {
    if (_android != null) await _plugin.cancelAll();
  }
}
