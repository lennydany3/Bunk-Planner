import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../../theme/app_colors.dart';

/// Draws [child] next to the screen, where nobody sees it, and returns it as
/// a PNG. It looks the same on every phone.
Future<Uint8List> takePicture(BuildContext context, Widget child) async {
  const width = 390.0, pixelRatio = 3.0;
  final key = GlobalKey();
  final entry = OverlayEntry(
    builder: (context) => Positioned(
      left: -2 * width,
      top: 0,
      width: width,
      child: ExcludeSemantics(
        child: MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.noScaling, boldText: false),
          child: RepaintBoundary(
            key: key,
            child: Material(color: AppColors.black, child: child),
          ),
        ),
      ),
    ),
  );
  Overlay.of(context, rootOverlay: true).insert(entry);
  try {
    await WidgetsBinding.instance.endOfFrame;
    final page =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await page.toImage(pixelRatio: pixelRatio);
    final solid = _onBlack(image);
    image.dispose();
    try {
      final png = await solid.toByteData(format: ui.ImageByteFormat.png);
      return png!.buffer.asUint8List();
    } finally {
      solid.dispose();
    }
  } finally {
    entry
      ..remove()
      ..dispose();
  }
}

/// The last row of pixels may be see-through, which would show as a line.
ui.Image _onBlack(ui.Image image) {
  final recorder = ui.PictureRecorder();
  Canvas(recorder)
    ..drawColor(AppColors.black, BlendMode.src)
    ..drawImage(image, Offset.zero, Paint());
  final picture = recorder.endRecording();
  final solid = picture.toImageSync(image.width, image.height);
  picture.dispose();
  return solid;
}
