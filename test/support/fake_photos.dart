import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bunk_planner/models/reader_problem.dart';
import 'package:bunk_planner/models/shared_timetable.dart';
import 'package:bunk_planner/services/photo_service.dart';
import 'package:bunk_planner/services/reader_service.dart';
import 'package:bunk_planner/utils/photo_picture.dart';

import 'sample_reading.dart';

class FakePhotos implements PhotoService {
  /// Null closes the camera or gallery.
  String? next = '/cache/photo.jpg';
  bool isBroken = false;

  /// The timetable of a QR code in the photo.
  SharedTimetable? shared;
  final forgotten = <String>[];
  PhotoPicture picture = PhotoPicture(Uint8List(100), 10, 10);

  @override
  Future<String?> pick({required bool withCamera}) async => next;

  @override
  Future<SmallPhoto> shrink(String path) async {
    if (isBroken) throw const FormatException();
    return (jpeg: Uint8List(3), picture: picture, shared: shared);
  }

  @override
  Future<void> forget(String path) async => forgotten.add(path);
}

/// Answers with the sample of the spec unless told otherwise.
class FakeReader implements ReaderService {
  FakeReader([Object? reply]) : reply = reply ?? sampleReply();

  Object? reply;

  /// Thrown one after the other before [reply].
  final problems = <ReaderException>[];
  final tokens = <String>[];

  /// The answer waits for this.
  Future<void>? wait;
  bool isCancelled = false;

  @override
  String get url => '';

  @override
  Future<Object?> read(
    List<int> jpeg, {
    required String token,
    required Future<void> cancelled,
  }) async {
    tokens.add(token);
    unawaited(cancelled.then((_) => isCancelled = true));
    await wait;
    if (problems.isNotEmpty) throw problems.removeAt(0);
    return reply;
  }
}

/// The photo of the spec, which is not in the repo. Null without it.
Future<PhotoPicture?> samplePicture() async {
  final file = File('uploads/design/phase6/sample/timetable_sample.png');
  if (!file.existsSync()) return null;
  final codec = await ui.instantiateImageCodec(file.readAsBytesSync());
  final image = (await codec.getNextFrame()).image;
  final data = await image.toByteData();
  return PhotoPicture.of(data!.buffer.asUint8List(), image.width, image.height);
}
