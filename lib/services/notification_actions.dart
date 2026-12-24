import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/attendance_book.dart';
import '../models/class_record.dart';
import '../models/subject.dart';
import '../utils/attendance_calculator.dart';
import '../utils/class_schedule.dart';
import '../utils/notification_plan.dart';
import 'app_link.dart';
import 'attendance_database.dart';
import 'notification_service.dart';
import 'settings_service.dart';

/// Android starts this when a button on a question is pressed, also while the
/// app is closed. It has its own memory, so it cannot use the providers.
@pragma('vm:entry-point')
Future<void> onNotificationButton(NotificationResponse response) async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  final recordId = response.payload;
  final status = NotificationService.statusOf(response.actionId);
  if (recordId == null || status == null) return;

  final low = await answerQuestion(
    recordId,
    status,
    database: AttendanceDatabase(isShared: false),
    settings: SettingsService(),
    now: DateTime.now(),
  );
  AppLink.tellApp();
  if (low != null && !AppLink.isOnScreen) {
    await NotificationService().warn(low.subjectId, low.title, low.text);
  }
}

/// Saves the answer to one question and closes [database]. Returns the warning
/// to show, if the skip used up the second to last or last one.
Future<({int subjectId, String title, String text})?> answerQuestion(
  String recordId,
  ClassStatus status, {
  required AttendanceDatabase database,
  required SettingsService settings,
  required DateTime now,
}) async {
  final (:minimum, :semesterEnds, :warnWhenLow) = await settings.load().then(
    (s) => (
      minimum: s.minimum,
      semesterEnds: s.semesterEnds,
      warnWhenLow: s.warnWhenLow,
    ),
  );
  ({int subjectId, String title, String text})? low;
  var isMarked = false;
  try {
    await database.change((book) {
      final mark = markClass(
        book,
        recordId,
        status,
        semesterEnds: semesterEnds,
      );
      if (mark == null) return const BookChange();
      isMarked = true;

      // The warning needs the totals that the app would show.
      AttendanceResult resultFor(Subject subject) {
        final hours = hoursOf(book, subject);
        return calculateAttendance(
          attended: hours.attended,
          held: hours.held,
          minimum: minimum,
          hoursPerClass: hours.hoursPerClass,
        );
      }

      book.apply(catchUp(book, now: now, semesterEnds: semesterEnds));
      final subject = book.subject(mark.records.single.subjectId);
      final before = resultFor(subject);
      book.apply(mark);
      if (warnWhenLow && status == ClassStatus.skipped) {
        final warning = lowWarning(subject.code, before, resultFor(subject));
        if (warning case (:final title, :final text)) {
          low = (subjectId: subject.id, title: title, text: text);
        }
      }
      return mark;
    });
  } finally {
    await database.close();
  }
  if (isMarked) await settings.saveLastChange(now);
  return low;
}
