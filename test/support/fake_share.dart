import 'dart:typed_data';

import 'package:bunk_planner/services/share_service.dart';

class FakeShare implements ShareService {
  final images = <Uint8List>[];
  final texts = <String>[];
  bool fails = false;

  @override
  Future<void> shareImage(Uint8List png) async {
    if (fails) throw const FormatException();
    images.add(png);
  }

  @override
  Future<void> shareText(String text) async {
    if (fails) throw const FormatException();
    texts.add(text);
  }
}
