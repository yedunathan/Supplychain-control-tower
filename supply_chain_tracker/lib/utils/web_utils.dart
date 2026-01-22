import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:web/web.dart' as web;
import 'package:url_launcher/url_launcher.dart';

/// Opens a URL in a new browser tab.
/// Uses package:web directly on web platform for reliable behavior.
Future<void> openUrl(String url) async {
  if (kIsWeb) {
    // Use package:web directly for web platform
    web.window.open(url, '_blank');
  } else {
    // Use url_launcher for other platforms
    final uri = Uri.parse(url);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      // Ignore errors
    }
  }
}
