/// Finds the QR code of a shared timetable in a photo. Pure functions.
library;

import 'dart:typed_data';

import 'package:zxing2/qrcode.dart';

import '../models/shared_timetable.dart';
import 'timetable_link.dart';

/// [rgba] has 4 bytes a pixel. Null if there is no code, or one that is not a
/// timetable from Bunk.
SharedTimetable? timetableInPhoto(Uint8List rgba, int width, int height) {
  // Red and blue trade places here, which gives the same grey.
  final grey = RGBLuminanceSource(
    width,
    height,
    rgba.buffer.asInt32List(rgba.offsetInBytes, width * height),
  );
  // The second way helps with even light, the third with a light code on a
  // dark page.
  for (final binarizer in [
    () => HybridBinarizer(grey),
    () => GlobalHistogramBinarizer(grey),
    () => HybridBinarizer(InvertedLuminanceSource(grey)),
  ]) {
    final text = _read(binarizer);
    if (text == null) continue;
    final data = text.indexOf('#');
    return data < 0 ? null : decodeTimetable(text.substring(data + 1));
  }
  return null;
}

String? _read(Binarizer Function() binarizer) {
  try {
    return QRCodeReader()
        .decode(
          BinaryBitmap(binarizer()),
          hints: DecodeHints()..put(DecodeHintType.tryHarder),
        )
        .text;
  } catch (_) {
    // Most photos have no code. The package also throws plain range errors
    // for things that only look like one.
    return null;
  }
}
