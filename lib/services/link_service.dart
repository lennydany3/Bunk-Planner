import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens web pages in the browser of the phone.
class LinkService {
  /// Returns whether a browser took it.
  Future<bool> open(String url) async {
    try {
      return await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
    } on PlatformException {
      return false;
    }
  }
}
