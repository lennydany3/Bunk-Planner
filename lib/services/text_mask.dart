import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../theme/app_text_styles.dart';

/// Draws [text] as big as it fits in [width] x [height] cells and returns how
/// covered each cell is, from 0 to 255.
///
/// Up to two characters sit on the left, longer text is centred.
Future<Uint8List> drawTextMask(String text, int width, int height) async {
  if (text.isEmpty) return Uint8List(0);
  var painter = _layout(text, height * 1.2);
  if (painter.width > width * 0.88) {
    final size = height * 1.2 * width * 0.88 / painter.width;
    painter.dispose();
    painter = _layout(text, size);
  }

  // Draw once to find where the ink is, then again in the right place.
  final probeWidth = painter.width.ceil() + 20;
  final probeHeight = painter.height.ceil();
  final probe = await _draw(
    painter,
    const Offset(10, 0),
    probeWidth,
    probeHeight,
  );
  var top = probeHeight, left = probeWidth;
  for (var y = 0, i = 0; y < probeHeight; y++) {
    for (var x = 0; x < probeWidth; x++, i++) {
      if (probe[i] <= 128) continue;
      if (y < top) top = y;
      if (x < left) left = x;
    }
  }
  final baseline = painter.computeDistanceToActualBaseline(
    TextBaseline.alphabetic,
  );
  final inkHeight = baseline - top;
  final offset = Offset(
    text.length > 2 ? (width - painter.width) / 2 : 2.0 - (left - 10),
    (height - inkHeight) / 2 - top,
  );
  final mask = await _draw(painter, offset, width, height);
  painter.dispose();
  return mask;
}

TextPainter _layout(String text, double size) => TextPainter(
  text: TextSpan(
    text: text,
    style: AppTextStyles.dots.copyWith(fontSize: size),
  ),
  textDirection: TextDirection.ltr,
  maxLines: 1,
)..layout();

Future<Uint8List> _draw(
  TextPainter painter,
  Offset offset,
  int width,
  int height,
) async {
  final recorder = ui.PictureRecorder();
  painter.paint(Canvas(recorder), offset);
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  picture.dispose();
  final data = await image.toByteData();
  image.dispose();
  final rgba = data!.buffer.asUint8List();
  final mask = Uint8List(width * height);
  for (var i = 0; i < mask.length; i++) {
    mask[i] = rgba[i * 4 + 3];
  }
  return mask;
}
