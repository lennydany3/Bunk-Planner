import 'package:flutter/foundation.dart';

import '../models/period.dart';
import '../models/subject.dart';
import '../models/week_class.dart';
import '../services/draft_service.dart';
import '../utils/photo_question.dart';
import '../utils/photo_week.dart';
import '../utils/subject_code.dart';
import '../utils/week_draft.dart';
import 'attendance_provider.dart';

part 'photo_check.dart';

/// The week while it is being filled in. The real timetable only changes with
/// [save].
class WeekEditor extends ChangeNotifier with _PhotoCheck {
  WeekEditor({required this._attendance, required this._drafts}) {
    _attendance.addListener(notifyListeners);
  }

  static const _mostUndos = 20;

  @override
  final AttendanceProvider _attendance;
  final DraftService _drafts;

  /// Null while nothing differs from the saved timetable.
  @override
  WeekDraft? _draft;
  @override
  final _before = <List<WeekClass>>[];
  @override
  int? _chosen;
  Future<void> _writes = Future.value();

  Future<void> get saved => _writes;

  Future<void> load() async {
    final text = await _drafts.load();
    _draft = text == null ? null : WeekDraft.fromJson(text);
  }

  @override
  WeekDraft get draft =>
      _draft?.onlySubjects({for (final s in _attendance.subjects) s.id}) ??
      _attendance.savedWeek;

  bool get hasChanges => _draft != null && !draft.sameAs(_attendance.savedWeek);

  List<Subject> get subjects => [..._attendance.subjects, ...draft.newSubjects];

  @override
  Subject subject(int id) => subjects.firstWhere((s) => s.id == id);

  /// The subject that a tap puts into a cell. Null without subjects.
  Subject? get chosen {
    final all = subjects;
    for (final s in all) {
      if (s.id == _chosen) return s;
    }
    return all.firstOrNull;
  }

  void choose(Subject subject) {
    _chosen = subject.id;
    notifyListeners();
  }

  void tap(int weekday, int row) {
    if (chosen case final subject?) {
      _changeClasses(draft.tap(weekday, row, subject.id));
    }
  }

  void join(int weekday, int from, int to) {
    if (chosen case final subject?) {
      _changeClasses(draft.join(weekday, from, to, subject.id));
    }
  }

  /// From the editor of a single class. [next] is null to remove [old].
  @override
  void replace(WeekClass old, WeekClass? next) =>
      _changeClasses(draft.replace(old, next));

  bool get canUndo => _before.isNotEmpty;

  void undo() {
    if (canUndo) _change(draft.withClasses(_before.removeLast()));
  }

  void addSaturday() => _change(draft.withSaturday());

  void setPeriods(List<Period> periods) {
    if (listEquals(periods, draft.periods)) return;
    _before.clear(); // The old classes had other times.
    _change(draft.withPeriods(periods));
  }

  // New subjects.

  bool isNameTaken(String name) => _has((s) => s.name, name);

  bool isCodeTaken(String code) => _has((s) => s.code, code);

  bool _has(String Function(Subject) read, String text) =>
      subjects.any((s) => read(s).toLowerCase() == text.trim().toLowerCase());

  /// A free code for [name].
  String codeFor(String name) => name.trim().isEmpty
      ? ''
      : uniqueCode(makeCode(name), subjects.map((s) => s.code));

  void addSubject({required String name, required String code}) {
    final subject = Subject(
      id: nextNewId(draft.newSubjects),
      name: name.trim(),
      code: code.trim(),
    );
    _chosen = subject.id;
    _change(draft.withSubject(subject));
  }

  // Finishing.

  /// Makes the draft the real timetable. Returns whether it has new subjects.
  bool save() {
    final done = draft;
    _attendance.saveWeek(done);
    _saveClassName();
    discard();
    return done.newSubjects.isNotEmpty;
  }

  /// Back to the saved timetable.
  void discard() {
    _photo = null;
    _draftBefore = null;
    _draft = null;
    _before.clear();
    _chosen = null;
    _store(null);
    notifyListeners();
  }

  @override
  void _changeClasses(WeekDraft next) {
    final old = draft;
    if (listEquals(old.classes, next.classes)) return;
    _before.add(old.classes);
    if (_before.length > _mostUndos) _before.removeAt(0);
    _change(next);
  }

  void _change(WeekDraft next) {
    if (_photo case final photo?) {
      _photo = photo.withDraft(next);
    } else {
      _store(next.toJson());
    }
    _draft = next;
    notifyListeners();
  }

  void _store(String? text) {
    _writes = _writes
        .then((_) => _drafts.save(text))
        .catchError(
          (Object error, StackTrace stack) => FlutterError.reportError(
            FlutterErrorDetails(
              exception: error,
              stack: stack,
              library: 'week editor',
              context: ErrorDescription('while saving the draft'),
            ),
          ),
        );
  }

  @override
  void dispose() {
    _attendance.removeListener(notifyListeners);
    super.dispose();
  }
}
