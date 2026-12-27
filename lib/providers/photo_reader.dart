import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/photo_reading.dart';
import '../models/reader_problem.dart';
import '../services/account_service.dart';
import '../services/photo_service.dart';
import '../services/reader_service.dart';
import '../utils/photo_picture.dart';
import '../utils/printed_subjects.dart';
import '../utils/shared_week.dart';
import '../utils/timetable_reader.dart';
import 'attendance_provider.dart';
import 'week_editor.dart';

enum ReadingStep { shrinking, reading, checking, done, problem }

/// Reads a timetable photo, from picking it to the grid with its questions.
class PhotoReader extends ChangeNotifier {
  PhotoReader({
    required this._attendance,
    required this._editor,
    required this._accounts,
    required this._photos,
    required this._reader,
    required this.isAvailable,
  });

  final AttendanceProvider _attendance;
  final WeekEditor _editor;
  final AccountService _accounts;
  final PhotoService _photos;
  final ReaderService _reader;
  final bool isAvailable;

  String? _path;
  SmallPhoto? _small;
  PhotoReading? _reading;
  List<PrintedSubject> _choices = const [];
  final _picks = <String, String?>{};
  ReadingStep _step = ReadingStep.shrinking;
  ReaderProblem? _problem;
  int _secondsLeft = 0;
  Timer? _second;

  /// Done when this reading is not wanted any more.
  Completer<void> _cancelled = Completer();
  bool _isDisposed = false;

  ReadingStep get step => _step;

  /// Set while [step] is [ReadingStep.problem].
  ReaderProblem? get problem => _problem;

  /// Until it makes sense to try again.
  int get secondsLeft => _secondsLeft;
  PhotoPicture? get picture => _small?.picture;

  /// Returns false if nothing was picked.
  Future<bool> pick({required bool withCamera}) async {
    final path = await _photos.pick(withCamera: withCamera);
    if (path == null || _isDisposed) return false;
    cancel();
    _path = path;
    return true;
  }

  /// Reads the picked photo, or tries again.
  Future<void> read() async {
    _stop();
    final cancelled = _cancelled = Completer<void>();
    bool isOver() => cancelled.isCompleted || _isDisposed;
    try {
      _go(ReadingStep.shrinking);
      final small = _small ??= await _shrink();
      if (isOver()) return;
      // A QR code from Bunk has everything in it. Nothing leaves the phone.
      if (small.shared case final shared?) {
        _editor.startPhoto(
          weekOfShared(shared, existing: _attendance.subjects),
        );
        _deleteCopy();
        _go(ReadingStep.done);
        return;
      }
      _go(ReadingStep.reading);
      final reply = await _ask(small.jpeg, cancelled.future);
      if (isOver()) return;
      _go(ReadingStep.checking);
      final reading = PhotoReading.fromJson(reply);
      if (reading == null) {
        throw const ReaderException(ReaderProblem.unreadable);
      }
      _reading = reading;
      _picks.clear();
      _choices = choicesOf(reading);
      if (_choices.isEmpty) finish();
      _deleteCopy();
      _go(ReadingStep.done);
    } on ReaderException catch (error) {
      if (!isOver()) _fail(error);
    } on AccountOffline {
      if (!isOver()) {
        _fail(const ReaderException(ReaderProblem.noInternet));
      }
    } catch (error, stack) {
      if (isOver()) return;
      _fail(const ReaderException(ReaderProblem.down));
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'photo reader',
        ),
      );
    }
  }

  Future<SmallPhoto> _shrink() async {
    try {
      return await _photos.shrink(_path!);
    } catch (_) {
      // Not a picture, or in a format this phone cannot open.
      throw const ReaderException(ReaderProblem.unreadable);
    }
  }

  Future<Object?> _ask(Uint8List jpeg, Future<void> cancelled) async {
    for (final isNew in [false, true]) {
      final token = await _accounts.token(isNew: isNew);
      if (token == null) break;
      try {
        return await _reader.read(jpeg, token: token, cancelled: cancelled);
      } on ReaderException catch (error) {
        // An old token gets one more try with a new one.
        if (error.problem != ReaderProblem.signIn || isNew) rethrow;
      }
    }
    throw const ReaderException(ReaderProblem.signIn);
  }

  void _fail(ReaderException error) {
    _problem = error.problem;
    if (error.problem == ReaderProblem.busy) {
      _secondsLeft = error.seconds;
      _second = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (--_secondsLeft <= 0) timer.cancel();
        notifyListeners();
      });
    }
    _go(ReadingStep.problem);
  }

  void _go(ReadingStep step) {
    _step = step;
    if (step != ReadingStep.problem) _problem = null;
    if (!_isDisposed) notifyListeners();
  }

  void _stop() {
    if (!_cancelled.isCompleted) _cancelled.complete();
    _second?.cancel();
    _secondsLeft = 0;
  }

  /// Stops the upload as well.
  void cancel() {
    _stop();
    _deleteCopy();
    _small = null;
    _reading = null;
    _choices = const [];
    _picks.clear();
  }

  /// The photo in the gallery stays.
  void _deleteCopy() {
    if (_path case final path?) unawaited(_photos.forget(path));
    _path = null;
  }

  // Codes that stand for one of several subjects.

  List<PrintedSubject> get choices => _choices;

  bool hasPicked(PrintedSubject choice) => _picks.containsKey(choice.code);

  /// Null for none of them.
  String? pickFor(PrintedSubject choice) => _picks[choice.code];

  void choose(PrintedSubject choice, String? option) {
    _picks[choice.code] = option;
    notifyListeners();
  }

  /// Fills the grid, for someone to check.
  void finish() {
    if (_reading case final reading?) {
      _editor.startPhoto(
        readTimetable(reading, picks: _picks, existing: _attendance.subjects),
      );
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _stop();
    super.dispose();
  }
}
