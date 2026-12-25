import 'package:flutter/foundation.dart';

import '../services/app_link.dart';
import '../services/notification_service.dart';
import '../utils/notification_plan.dart';
import 'attendance_provider.dart';

/// Keeps the notifications in step with the timetable, and handles the two
/// switches in Profile.
class Reminders extends ChangeNotifier {
  Reminders({required this._attendance, required this._service});

  final AttendanceProvider _attendance;
  final NotificationService _service;

  List<Question>? _planned;
  Future<void> _work = Future.value();
  bool _isCleaning = false;
  bool _isAsking = false;
  bool _isRefused = false;
  String? _opened;

  /// Android does not allow notifications, so a switch could not turn on.
  bool get isRefused => _isRefused;

  /// Done once everything so far reached Android.
  Future<void> get done => _work;

  /// Call after the attendance is loaded.
  void start() {
    AppLink.listen(_attendance.reload);
    _attendance.addListener(_update);
    _do(
      () => _service.start((recordId) {
        _opened = recordId;
        notifyListeners();
      }),
    );
    _update();
  }

  /// The record id of a question that was tapped, or an empty text for
  /// another notification. Null after it was taken once.
  String? takeOpened() {
    final opened = _opened;
    _opened = null;
    return opened;
  }

  void _update() {
    final questions = _attendance.questions;
    if (!listEquals(questions, _planned)) {
      _planned = questions;
      _do(() => _service.plan(questions));
    }
    if (_isCleaning) return;
    _isCleaning = true;
    _do(() {
      _isCleaning = false;
      return _service.cancelOthers(
        _attendance.questions,
        _attendance.isStillAsked,
      );
    });
  }

  void _do(Future<void> Function() step) {
    _work = _work.then((_) => step()).catchError((
      Object error,
      StackTrace stack,
    ) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'reminders',
          context: ErrorDescription('while talking to Android'),
        ),
      );
    });
  }

  // The switches.

  Future<void> toggleAskAfterClass() => _toggle(
    isOn: _attendance.askAfterClass,
    set: _attendance.setAskAfterClass,
  );

  Future<void> toggleWarnWhenLow() =>
      _toggle(isOn: _attendance.warnWhenLow, set: _attendance.setWarnWhenLow);

  /// For the intro. Both stay off if Android does not allow notifications.
  Future<void> turnOnBoth() async {
    if (!await _mayNotify()) return;
    _attendance
      ..setAskAfterClass(true)
      ..setWarnWhenLow(true);
  }

  Future<void> _toggle({
    required bool isOn,
    required void Function(bool) set,
  }) async {
    if (isOn) return set(false);
    if (await _mayNotify()) set(true);
  }

  /// Switches that are on without permission ask for it, or turn off.
  Future<void> profileOpened() async {
    if (!_attendance.askAfterClass && !_attendance.warnWhenLow) return;
    if (_isAsking || await _mayNotify()) return;
    _attendance
      ..setAskAfterClass(false)
      ..setWarnWhenLow(false);
  }

  Future<bool> _mayNotify() async {
    if (_isAsking) return false;
    _isAsking = true;
    var isAllowed = false;
    try {
      isAllowed = await _service.isAllowed() || await _service.askPermission();
    } on Exception catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'reminders',
        ),
      );
    } finally {
      _isAsking = false;
    }
    _isRefused = !isAllowed;
    notifyListeners();
    return isAllowed;
  }

  /// While the app is on screen it shows low attendance itself.
  set isOnScreen(bool value) => AppLink.isOnScreen = value;

  /// For "Delete data".
  void cancelAll() {
    _isRefused = false;
    _do(_service.cancelAll);
  }

  @override
  void dispose() {
    _attendance.removeListener(_update);
    AppLink.stop();
    super.dispose();
  }
}
