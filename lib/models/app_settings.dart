import '../config/app_constants.dart';

class AppSettings {
  const AppSettings({
    this.minimum = AppConstants.minimumDefault,
    this.askAfterClass = false,
    this.warnWhenLow = false,
    this.introDone = false,
    this.personName = '',
    this.className = '',
    this.semesterEnds,
  });

  final int minimum;
  final bool askAfterClass;
  final bool warnWhenLow;
  final bool introDone;
  final String personName;
  final String className;

  /// The last day with classes, if known.
  final DateTime? semesterEnds;

  AppSettings copyWith({
    int? minimum,
    bool? askAfterClass,
    bool? warnWhenLow,
    bool? introDone,
    String? personName,
    String? className,
    DateTime? semesterEnds,
  }) => AppSettings(
    minimum: minimum ?? this.minimum,
    askAfterClass: askAfterClass ?? this.askAfterClass,
    warnWhenLow: warnWhenLow ?? this.warnWhenLow,
    introDone: introDone ?? this.introDone,
    personName: personName ?? this.personName,
    className: className ?? this.className,
    semesterEnds: semesterEnds ?? this.semesterEnds,
  );
}
