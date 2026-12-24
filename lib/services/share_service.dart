import 'dart:io';
import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

/// Opens the share menu of the phone, with WhatsApp and all other apps.
class ShareService {
  Future<void> shareImage(Uint8List png) async {
    // Always the same file, so that old pictures do not pile up.
    final file = File('${Directory.systemTemp.path}/timetable.png');
    await file.writeAsBytes(png, flush: true);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path, mimeType: 'image/png')]),
    );
  }

  Future<void> shareText(String text) async {
    await SharePlus.instance.share(ShareParams(text: text));
  }
}
