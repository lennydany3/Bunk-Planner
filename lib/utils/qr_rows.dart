/// The QR code of a shared timetable. Pure functions.
library;

import 'package:qr/qr.dart';

import '../models/shared_timetable.dart';
import 'timetable_link.dart';

/// A code with more squares a side is hard to scan from a phone.
const mostQrSquares = 69;

/// One string per row, `1` for a dark square. Leaves out the names of the
/// subjects if they make the code too dense.
List<String> qrRowsFor(SharedTimetable timetable, {required String site}) {
  final code = _codeFor(timetable, site);
  return _rows(
    code.moduleCount <= mostQrSquares
        ? code
        : _codeFor(timetable.withoutNames(), site),
  );
}

QrCode _codeFor(SharedTimetable timetable, String site) => QrCode(
  // Capitals take less room, and the address means the same.
  payload: QrPayload()
    ..addString('${site.toUpperCase()}/')
    ..addString('#')
    ..addString(encodeTimetable(timetable)),
  errorCorrectLevel: QrErrorCorrectLevel.low,
);

List<String> _rows(QrCode code) {
  final image = QrImage(code);
  return [
    for (var y = 0; y < image.moduleCount; y++)
      [
        for (var x = 0; x < image.moduleCount; x++)
          image.isDark(y, x) ? '1' : '0',
      ].join(),
  ];
}
