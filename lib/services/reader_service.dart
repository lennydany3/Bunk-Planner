import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/reader_problem.dart';

/// Sends a photo to the Worker, which asks the model.
class ReaderService {
  ReaderService(this.url, {this._newClient = http.Client.new});

  /// The Worker gives the model 40 seconds.
  static const _patience = Duration(seconds: 60);

  final String url;
  final http.Client Function() _newClient;

  /// The reply as JSON. Stops the upload when [cancelled] is done.
  Future<Object?> read(
    List<int> jpeg, {
    required String token,
    required Future<void> cancelled,
  }) async {
    final client = _newClient();
    unawaited(cancelled.then((_) => client.close()));
    try {
      final answer = await client
          .post(
            Uri.parse('$url/v1/timetable'),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'image': base64Encode(jpeg)}),
          )
          .timeout(_patience);
      final body = _decode(answer.bodyBytes);
      if (answer.statusCode == 200 && body != null) return body;
      throw _problem(body);
    } on SocketException {
      throw const ReaderException(ReaderProblem.noInternet);
    } on http.ClientException {
      throw const ReaderException(ReaderProblem.noInternet);
    } on TimeoutException {
      throw const ReaderException(ReaderProblem.down);
    } finally {
      client.close();
    }
  }

  static Object? _decode(List<int> bytes) {
    try {
      return jsonDecode(utf8.decode(bytes));
    } on FormatException {
      return null;
    }
  }

  static ReaderException _problem(Object? body) {
    final code = body is Map ? body['error'] : null;
    final seconds = body is Map ? body['seconds'] : null;
    return ReaderException(switch (code) {
      'sign_in' => ReaderProblem.signIn,
      'busy' => ReaderProblem.busy,
      'daily_limit' => ReaderProblem.dailyLimit,
      'unreadable' || 'too_big' => ReaderProblem.unreadable,
      'not_a_timetable' => ReaderProblem.notATimetable,
      _ => ReaderProblem.down,
    }, seconds: seconds is int ? seconds : 60);
  }
}
