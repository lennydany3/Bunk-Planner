import 'app_settings.dart';
import 'attendance_book.dart';

/// Everything one person entered: what a backup holds.
class TimetableCopy {
  const TimetableCopy({required this.book, required this.settings});

  final AttendanceBook book;
  final AppSettings settings;

  bool get isEmpty => book.subjects.isEmpty;
}

/// The one in the cloud.
class CloudCopy {
  const CloudCopy({
    required this.content,
    required this.revision,
    this.savedAt,
    this.writeId = '',
  });

  /// As packed by `packBackup`. Not checked yet.
  final Map<String, Object?> content;

  /// Goes up by one with every backup.
  final int revision;
  final DateTime? savedAt;

  /// Made up by the phone for each backup, so it knows its own again.
  final String writeId;
}
