import '../utils/backup_format.dart';
import 'timetable_copy.dart';

/// Someone who signed in and has a backup, as the admin page sees them.
class Customer {
  const Customer({required this.uid, this.savedAt, this.copy, this.fault});

  /// Reads a backup. One that cannot be read still shows up in the list.
  factory Customer.read(String uid, CloudCopy cloud) {
    try {
      final copy = unpackBackup(cloud.content);
      return Customer(uid: uid, savedAt: cloud.savedAt, copy: copy);
    } on BackupException catch (error) {
      return Customer(uid: uid, savedAt: cloud.savedAt, fault: error.fault);
    }
  }

  final String uid;
  final DateTime? savedAt;

  /// Null if there is a [fault].
  final TimetableCopy? copy;
  final BackupFault? fault;

  String get name {
    final name = copy?.settings.personName.trim() ?? '';
    return name.isEmpty ? 'No name' : name;
  }

  String get className => copy?.settings.className.trim() ?? '';
}
