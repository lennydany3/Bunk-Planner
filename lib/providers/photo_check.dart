part of 'week_editor.dart';

/// Checking a week that was read from a photo. It lives only in memory: a week
/// that nobody checked must never turn up as a draft later.
mixin _PhotoCheck on ChangeNotifier {
  AttendanceProvider get _attendance;
  abstract WeekDraft? _draft;
  set _chosen(int? id);
  List<List<WeekClass>> get _before;
  WeekDraft get draft;
  Subject subject(int id);
  void replace(WeekClass old, WeekClass? next);
  void _changeClasses(WeekDraft next);

  PhotoWeek? _photo;

  /// What was being filled in by hand before.
  WeekDraft? _draftBefore;

  bool get isCheckingPhoto => _photo != null;

  /// Whether saving takes the place of other weekly classes.
  bool get replacesClasses => _attendance.savedWeek.classes.isNotEmpty;

  /// What is left to look at.
  List<PhotoQuestion> get questions =>
      _photo?.questionsFor((id) => subject(id).code) ?? const [];

  void startPhoto(PhotoWeek photo) {
    if (_photo == null) _draftBefore = _draft;
    _before.clear();
    _chosen = null;
    _show(photo);
  }

  void _show(PhotoWeek photo) {
    _photo = photo;
    _draft = photo.draft;
    notifyListeners();
  }

  /// The first button of [question].
  void accept(PhotoQuestion question) {
    if (_photo case final photo?) _show(photo.accept(question));
  }

  /// The second button, if that is an answer.
  void decline(PhotoQuestion question) {
    if (_photo case final photo?) _show(photo.decline(question));
  }

  /// Someone picked a subject for [cell], or null for nothing.
  void put(GridCell cell, int? subjectId) {
    final old = draft.at(cell.weekday, cell.row)?.item;
    if (old != null) {
      replace(
        old,
        subjectId == null ? null : old.copyWith(subjectId: subjectId),
      );
    } else if (subjectId != null) {
      _changeClasses(draft.tap(cell.weekday, cell.row, subjectId));
    }
    if (_photo case final photo?) _show(photo.settle(cell));
  }

  /// Forgets the photo, and goes back to what was there before.
  void stopPhoto() {
    if (_photo == null) return;
    _photo = null;
    _draft = _draftBefore;
    _draftBefore = null;
    _before.clear();
    _chosen = null;
    notifyListeners();
  }

  void _saveClassName() {
    final name = _photo?.className ?? '';
    if (name.isEmpty || _attendance.className.isNotEmpty) return;
    _attendance.saveDetails(
      personName: _attendance.personName,
      className: name,
      semesterEnds: _attendance.semesterEnds,
    );
  }
}
