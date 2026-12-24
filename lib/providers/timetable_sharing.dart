import 'package:flutter/foundation.dart';

import '../config/app_constants.dart';
import '../models/shared_timetable.dart';
import '../services/share_service.dart';
import '../utils/qr_rows.dart';
import '../utils/timetable_link.dart';
import 'attendance_provider.dart';

/// Sends the timetable to other people, as a picture or as a link.
class TimetableSharing {
  TimetableSharing({required this._attendance, required this._service});

  final AttendanceProvider _attendance;
  final ShareService _service;
  bool _isBusy = false;

  /// Null without classes.
  SharedTimetable? get timetable => _attendance.sharedTimetable;

  List<String> qrRows(SharedTimetable timetable) =>
      qrRowsFor(timetable, site: AppConstants.siteUrl);

  /// False if it did not work.
  Future<bool> sendImage(Future<Uint8List> Function() draw) =>
      _send(() async => _service.shareImage(await draw()));

  Future<bool> sendLink(SharedTimetable timetable) => _send(() {
    final link = timetableLink(timetable, site: AppConstants.siteUrl);
    return _service.shareText(
      '${'${timetable.className} timetable'.trim()}\n$link',
    );
  });

  /// A second tap while the menu opens does nothing.
  Future<bool> _send(Future<void> Function() action) async {
    if (_isBusy) return true;
    _isBusy = true;
    try {
      await action();
      return true;
    } on Exception catch (error) {
      debugPrint('share: ${error.runtimeType}');
      return false;
    } finally {
      _isBusy = false;
    }
  }
}
