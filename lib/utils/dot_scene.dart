import 'package:flutter/foundation.dart';

import 'photo_picture.dart';

/// The looping clips in `assets/scenes/`.
enum DotClip {
  road(40, 'A scooter on an open road'),
  door(32, 'A classroom door still open'),
  classroom(24, 'A classroom with empty desks', file: 'class'),
  train(40, 'The view from a train going home'),
  gate(32, 'A locked college gate');

  const DotClip(this.frames, this.description, {this._file});

  final int frames;

  /// For screen readers.
  final String description;
  final String? _file;

  String get asset => 'assets/scenes/${_file ?? name}.jpg';
}

/// What a dot picture shows.
sealed class DotScene {
  const DotScene();
}

class ClipScene extends DotScene {
  const ClipScene(this.clip);

  final DotClip clip;

  @override
  bool operator ==(Object other) => other is ClipScene && other.clip == clip;

  @override
  int get hashCode => clip.hashCode;
}

/// Big text made of dots, such as `75%`.
class TextScene extends DotScene {
  const TextScene(this.text);

  final String text;

  @override
  bool operator ==(Object other) => other is TextScene && other.text == text;

  @override
  int get hashCode => text.hashCode;
}

/// The semester, one square per class hour.
class SemesterScene extends DotScene {
  const SemesterScene({
    required this.attended,
    required this.held,
    required this.total,
    this.recorded = const [],
  });

  // Hours whose order is not known. Their misses are spread out.
  final int attended;
  final int held;

  /// The hours after those, in order. True means went.
  final List<bool> recorded;
  final int total;

  @override
  bool operator ==(Object other) =>
      other is SemesterScene &&
      other.attended == attended &&
      other.held == held &&
      other.total == total &&
      listEquals(other.recorded, recorded);

  @override
  int get hashCode =>
      Object.hash(attended, held, total, Object.hashAll(recorded));
}

/// A QR code on a solid plate with moving dots around it.
class QrScene extends DotScene {
  const QrScene(this.rows);

  /// One string per row, `1` for a dark module.
  final List<String> rows;

  @override
  bool operator ==(Object other) =>
      other is QrScene && other.rows.join('/') == rows.join('/');

  @override
  int get hashCode => rows.join('/').hashCode;
}

/// The photo that is being read, with a band moving over it.
class PhotoScene extends DotScene {
  const PhotoScene(this.picture);

  final PhotoPicture picture;

  @override
  bool operator ==(Object other) =>
      other is PhotoScene && identical(other.picture, picture);

  @override
  int get hashCode => identityHashCode(picture);
}
