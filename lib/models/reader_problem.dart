/// Why a photo was not read.
enum ReaderProblem {
  noInternet,
  signIn,
  busy,
  dailyLimit,
  unreadable,
  notATimetable,
  down,
}

class ReaderException implements Exception {
  const ReaderException(this.problem, {this.seconds = 0});

  final ReaderProblem problem;

  /// How long to wait, if the reader is busy.
  final int seconds;

  @override
  String toString() => 'ReaderException: ${problem.name}';
}
