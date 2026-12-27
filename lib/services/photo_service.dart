import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../models/shared_timetable.dart';
import '../utils/photo_picture.dart';
import '../utils/qr_photo.dart';

/// [shared] is the timetable of a QR code from Bunk. Such a photo is never
/// sent, so its [jpeg] is empty.
typedef SmallPhoto = ({
  Uint8List jpeg,
  PhotoPicture picture,
  SharedTimetable? shared,
});

/// Picks a photo and makes it small enough to send.
class PhotoService {
  static const _longestSide = 1600;

  /// Quality 80, and less if it is still too big for the reader.
  static const _qualities = [80, 60, 40];
  static const _mostBytes = 1_100_000;

  static const _channel = MethodChannel('bunk_planner/photo');

  final _picker = ImagePicker();

  /// The path of a copy, or null if nothing was picked.
  Future<String?> pick({required bool withCamera}) async {
    final file = await _picker.pickImage(
      source: withCamera ? ImageSource.camera : ImageSource.gallery,
      requestFullMetadata: false,
    );
    return file?.path;
  }

  /// Turns it the right way up as well. Throws if it is no picture.
  Future<SmallPhoto> shrink(String path) async {
    final buffer = await ui.ImmutableBuffer.fromFilePath(path);
    final codec = await ui.instantiateImageCodecWithSize(
      buffer,
      getTargetSize: (width, height) {
        final scale = math.min(1.0, _longestSide / math.max(width, height));
        return ui.TargetImageSize(
          width: math.max(1, (width * scale).round()),
          height: math.max(1, (height * scale).round()),
        );
      },
    );
    final image = (await codec.getNextFrame()).image;
    codec.dispose();
    final width = image.width, height = image.height;
    final data = await image.toByteData();
    image.dispose();
    final rgba = data!.buffer.asUint8List();
    final (picture, shared) = await compute(_look, (rgba, width, height));
    if (shared != null) {
      return (jpeg: Uint8List(0), picture: picture, shared: shared);
    }
    for (final quality in _qualities) {
      final jpeg = await _channel.invokeMethod<Uint8List>('jpeg', {
        'rgba': rgba,
        'width': width,
        'height': height,
        'quality': quality,
      });
      if (jpeg!.length <= _mostBytes) {
        return (jpeg: jpeg, picture: picture, shared: null);
      }
    }
    throw const FormatException('too big');
  }

  static (PhotoPicture, SharedTimetable?) _look((Uint8List, int, int) job) => (
    PhotoPicture.of(job.$1, job.$2, job.$3),
    timetableInPhoto(job.$1, job.$2, job.$3),
  );

  /// Deletes the copy. The photo in the gallery stays.
  Future<void> forget(String path) async {
    if (!path.contains('/cache/')) return;
    try {
      await File(path).delete();
    } on FileSystemException {
      // Android clears the cache by itself.
    }
  }
}
