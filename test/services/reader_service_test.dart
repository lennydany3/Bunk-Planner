import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bunk_planner/models/reader_problem.dart';
import 'package:bunk_planner/services/reader_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  Future<Object?> read(
    Future<http.Response> Function(http.Request request) answer,
  ) => ReaderService(
    'https://reader',
    newClient: () => MockClient(answer),
  ).read([1, 2], token: 'abc', cancelled: Completer<void>().future);

  test('sends the photo with the token', () async {
    final reply = await read((request) async {
      expect(request.url.toString(), 'https://reader/v1/timetable');
      expect(request.headers['Authorization'], 'Bearer abc');
      expect(jsonDecode(request.body), {'image': 'AQI='});
      return http.Response('{"kind":"timetable"}', 200);
    });
    expect(reply, {'kind': 'timetable'});
  });

  test('every code of the Worker, and no internet', () async {
    Future<(ReaderProblem, int)> problem(
      Future<http.Response> Function() answer,
    ) async {
      try {
        await read((_) => answer());
      } on ReaderException catch (error) {
        return (error.problem, error.seconds);
      }
      fail('no problem');
    }

    for (final (code, expected) in [
      ('sign_in', ReaderProblem.signIn),
      ('too_big', ReaderProblem.unreadable),
      ('daily_limit', ReaderProblem.dailyLimit),
      ('unreadable', ReaderProblem.unreadable),
      ('not_a_timetable', ReaderProblem.notATimetable),
      ('down', ReaderProblem.down),
      ('new code', ReaderProblem.down),
    ]) {
      final (found, _) = await problem(
        () async => http.Response('{"error":"$code"}', 400),
      );
      expect(found, expected, reason: code);
    }
    expect(
      await problem(
        () async => http.Response('{"error":"busy","seconds":38}', 429),
      ),
      (ReaderProblem.busy, 38),
    );
    expect(
      (await problem(() async => http.Response('<html>', 502))).$1,
      ReaderProblem.down,
    );
    expect(
      (await problem(() async => throw const SocketException('x'))).$1,
      ReaderProblem.noInternet,
    );
  });

  test('cancelling stops a real upload', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final arrived = Completer<void>();
    server.listen((_) => arrived.complete()); // Never answers.
    final cancelled = Completer<void>();
    final reading = ReaderService('http://127.0.0.1:${server.port}')
        .read([1], token: 'abc', cancelled: cancelled.future);
    await arrived.future;
    cancelled.complete();
    await expectLater(reading, throwsA(isA<ReaderException>()));
    await server.close(force: true);
  });
}
