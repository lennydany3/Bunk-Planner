import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../utils/dot_scene.dart';
import '../utils/dot_sources.dart';

/// Decodes each clip once, the first time a picture needs it.
abstract final class ClipLoader {
  static final Map<DotClip, ClipFrames> _ready = {};
  static final Map<DotClip, Future<ClipFrames>> _loading = {};

  /// The clip if it is already decoded.
  static ClipFrames? cached(DotClip clip) => _ready[clip];

  static Future<ClipFrames> load(DotClip clip) =>
      _loading[clip] ??= _decode(clip);

  static Future<ClipFrames> _decode(DotClip clip) async {
    try {
      final buffer = await rootBundle.loadBuffer(clip.asset);
      final codec = await ui.instantiateImageCodecFromBuffer(buffer);
      final image = (await codec.getNextFrame()).image;
      codec.dispose();
      final sheetWidth = image.width;
      final data = await image.toByteData();
      image.dispose();
      // Off the main thread, so the first look at a clip does not stutter.
      final bytes = await compute(_cut, (
        data!.buffer.asUint8List(),
        sheetWidth,
        clip.frames,
      ), debugLabel: 'cut ${clip.name}');
      return _ready[clip] = ClipFrames(bytes, clip.frames);
    } catch (_) {
      _loading.remove(clip); // Let the next picture try again.
      rethrow;
    }
  }

  static Uint8List _cut((Uint8List, int, int) job) =>
      ClipFrames.cut(job.$1, job.$2, job.$3);
}
