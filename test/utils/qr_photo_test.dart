import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:bunk_planner/utils/qr_photo.dart';
import 'package:bunk_planner/utils/qr_rows.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr/qr.dart';

import 'timetable_link_test.dart' show designShared, expectSame;

const _side = 900;

/// A code in the middle of a grey picture, turned, with noise and a shadow.
Uint8List _photo(
  List<String> rows, {
  double degrees = 0,
  int noise = 0,
  bool isInverted = false,
  bool hasShadow = false,
}) {
  final random = math.Random(1);
  final out = Uint8List(_side * _side * 4);
  final turn = degrees * math.pi / 180;
  final square = 560 / rows.length;
  for (var y = 0; y < _side; y++) {
    for (var x = 0; x < _side; x++) {
      final dx = x - _side / 2, dy = y - _side / 2;
      final column =
          ((dx * math.cos(turn) + dy * math.sin(turn) + 280) / square).floor();
      final row = ((dy * math.cos(turn) - dx * math.sin(turn) + 280) / square)
          .floor();
      final isInside =
          row >= 0 && column >= 0 && row < rows.length && column < rows.length;
      final isDark = (isInside && rows[row][column] == '1') != isInverted;
      var light = isDark ? 30.0 : 225.0;
      if (hasShadow) light *= 1 - 0.5 * x / _side;
      if (noise > 0) light += random.nextInt(noise * 2) - noise;
      final i = (y * _side + x) * 4;
      out.fillRange(i, i + 3, light.round().clamp(0, 255));
      out[i + 3] = 255;
    }
  }
  return out;
}

void main() {
  final week = designShared();
  final rows = qrRowsFor(week, site: 'https://bunk.example');

  test('reads a code that is turned, noisy or in the shade', () {
    for (final (name, photo) in [
      ('straight', _photo(rows)),
      ('turned', _photo(rows, degrees: 12)),
      ('upside down', _photo(rows, degrees: 180)),
      ('noisy', _photo(rows, degrees: 5, noise: 40)),
      ('shade', _photo(rows, degrees: -7, noise: 10, hasShadow: true)),
      ('light on dark', _photo(rows, isInverted: true)),
    ]) {
      final found = timetableInPhoto(photo, _side, _side);
      expect(found, isNotNull, reason: name);
      expectSame(found, week);
    }
  });

  test('other codes and photos without one are no timetable', () {
    final other = QrImage(
      QrCode(
        payload: QrPayload()..addString('https://example.com/#menu'),
        errorCorrectLevel: QrErrorCorrectLevel.low,
      ),
    );
    final otherRows = [
      for (var y = 0; y < other.moduleCount; y++)
        [
          for (var x = 0; x < other.moduleCount; x++)
            other.isDark(y, x) ? '1' : '0',
        ].join(),
    ];
    expect(timetableInPhoto(_photo(otherRows), _side, _side), null);
    expect(timetableInPhoto(_photo(['0']), _side, _side), null);
    expect(timetableInPhoto(_photo(['0'], noise: 100), _side, _side), null);
    expect(timetableInPhoto(Uint8List(4), 1, 1), null);
  });

  test('reads a screenshot of the share page', () async {
    final file = File('test/screens/goldens/13_share_qr.png');
    final codec = await ui.instantiateImageCodec(file.readAsBytesSync());
    final image = (await codec.getNextFrame()).image;
    final data = await image.toByteData();
    final found = timetableInPhoto(
      data!.buffer.asUint8List(),
      image.width,
      image.height,
    );
    expect(found?.classes, isNotEmpty);
  });
}
