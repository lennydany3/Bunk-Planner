import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bunk_planner/utils/dot_math.dart';
import 'package:bunk_planner/utils/dot_renderer.dart';
import 'package:bunk_planner/utils/dot_sources.dart';
import 'package:bunk_planner/utils/slide_bar_frame.dart';
import 'package:bunk_planner/utils/tab_bar_frame.dart';
import 'package:flutter_test/flutter_test.dart';

/// Compares the port with frames drawn by the original `dots.js`. See
/// `test/fixtures/generate_dots_fixture.js`.
void main() {
  final fixture = jsonDecode(
    File('test/fixtures/dots_js.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final frames = fixture['frames'] as Map<String, dynamic>;
  const yellow = 0xFF30C4F4, blue = 0xFFFF7B3D;

  void expectFrame(String name, List<int> cells, int width) {
    final frame = frames[name] as Map<String, dynamic>;
    final packed = base64Decode(frame['cells'] as String);
    expect(width, frame['w']);
    expect(cells.length, width * (frame['h'] as int));
    var wrong = 0;
    for (var i = 0; i < cells.length; i++) {
      if (cells[i] != (packed[i >> 2] >> ((i & 3) * 2)) & 3) wrong++;
    }
    expect(wrong, 0, reason: '$name: $wrong of ${cells.length} cells differ');
  }

  void expectPixels(String name, Uint32List pixels, int width) =>
      expectFrame(name, [
        for (final p in pixels)
          switch (p) {
            yellow => 1,
            blue => 2,
            _ => 0,
          },
      ], width);

  final clip = ClipSource(
    ClipFrames(
      Uint8List.fromList([
        for (var f = 0; f < 40; f++)
          for (var y = 0; y < 214; y++)
            for (var x = 0; x < 260; x++) (x * 3 + y * 5 + f * 17) & 255,
      ]),
      40,
    ),
  );
  final text = TextSource(
    Uint8List.fromList([
      for (var y = 0; y < 214; y++)
        for (var x = 0; x < 260; x++) (x ^ y) & 32 != 0 ? 255 : 0,
    ]),
  );

  test('hash matches the JavaScript', () {
    for (final row in fixture['hashes'] as List) {
      final [x as int, y as int, value as num] = row as List;
      expect(hash(x, y), value, reason: '$x, $y');
    }
  });

  test('Bayer thresholds are (value + 0.5) * 16', () {
    expect(bayerThresholds, [
      8, 136, 40, 168, 200, 72, 232, 104, //
      56, 184, 24, 152, 248, 120, 216, 88, //
    ]);
    expect(bayerIndex(5, 6), 2 * 4 + 1);
  });

  test('colours use the pixel byte order', () {
    expect(argbToPixel(0xFFF4C430), yellow);
    expect(argbToPixel(0xFF3D7BFF), blue);
  });

  test('clip, change and text frames', () {
    final r = DotRenderer(260, 214);
    r.draw(source: clip, color: yellow, seconds: 1, nowMs: 1000);
    expectPixels('clip', r.pixels, 260);
    for (final ms in [150, 380, 600]) {
      r.draw(
        source: text,
        color: blue,
        seconds: (1000 + ms) / 1000,
        nowMs: 1000.0 + ms,
        oldSource: clip,
        oldColor: yellow,
        progress: ms / DotRenderer.changeMs,
      );
      expectPixels('change$ms', r.pixels, 260);
    }
    r.draw(source: text, color: blue, seconds: 2.5, nowMs: 2500);
    expectPixels('text', r.pixels, 260);
  });

  test('semester grid, tall clip and QR frames', () {
    void check(String name, DotSource source, int height) {
      final r = DotRenderer(260, height, eatenEdge: false)
        ..draw(source: source, color: yellow, seconds: 1, nowMs: 1000);
      expectPixels(name, r.pixels, 260);
    }

    check('grid', SemesterSource(attended: 179, held: 223, total: 320), 214);
    check('tallClip', clip, 274);
    check('qr', QrSource((fixture['qr'] as String).split('/')), 274);
  });

  test('slide bar frames', () {
    void check(String name, double t, double position, double fill) {
      final pixels = Uint32List(175 * 28);
      drawSlideDots(
        pixels,
        width: 175,
        height: 28,
        color: yellow,
        seconds: t,
        position: position,
        handleColumn: (position * 294 + 28) / 2,
        fill: fill,
      );
      expectPixels(name, pixels, 175);
    }

    check('slideIdle', 1, 0, 0);
    check('slideHalf', 1.1, 0.5, 0);
    check('slideFilling', 2.21, 1, 0.5);
  });

  test('tab bar frames', () {
    const icons = [todayIcon, daysOffIcon, subjectsIcon, profileIcon];
    void check(String name, int from, int to, double now, double q, int up) {
      final cells = List.filled(175 * 36, 0);
      void paint(CellRect r, int value, [int dx = 0, int dy = 0]) {
        for (var y = r.y + dy; y < r.y + dy + r.height && y < 36; y++) {
          for (var x = r.x + dx; x < r.x + dx + r.width && x < 175; x++) {
            cells[y * 175 + x] = value;
          }
        }
      }

      final block = tabBlockCells(
        columns: 175,
        rows: 36,
        tabs: 4,
        from: from,
        to: to,
        progress: q,
        nowMs: now,
      );
      for (final r in block) {
        paint(r, to == 3 ? 2 : 1);
      }
      for (final (i, icon) in icons.indexed) {
        final active = i == to;
        for (final r in iconRuns(icon)) {
          paint(
            r,
            active && q > 0.45 ? 0 : 3,
            tabIconColumn(i, 43.75),
            7 - (active ? up : 0),
          );
        }
      }
      expectFrame(name, cells, 175);
    }

    check('tabIdle', 1, 1, 2000, 1, 0);
    check('tabMoving', 1, 3, 2240, 240 / tabChangeMs, 0);
    check('tabHop', 1, 3, 2460, 460 / tabChangeMs, tabHopCells(200));
    expect(tabHopCells(225), 3);
    expect(tabHopCells(-100), 0);
  });

  test('cells always cover whole screen pixels', () {
    for (final ratio in [1.0, 1.5, 2.0, 2.625, 2.75, 3.0, 3.5, 4.0]) {
      for (final width in [320.0, 360.0, 390.0, 411.4, 480.0]) {
        final grid = CellGrid.fit(
          width: width,
          height: width * 321 / 390,
          idealCell: width / 260,
          devicePixelRatio: ratio,
        );
        final pixels = grid.cellSize * ratio;
        expect(pixels, closeTo(pixels.round(), 1e-9));
        expect(grid.columns * grid.cellSize, greaterThan(width - 0.01));
      }
    }
    final design = CellGrid.fit(
      width: 390,
      height: 321,
      idealCell: 1.5,
      devicePixelRatio: 2,
    );
    expect((design.columns, design.rows), (260, 214));
  });
}
