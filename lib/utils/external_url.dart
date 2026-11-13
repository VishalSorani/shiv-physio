import 'package:url_launcher/url_launcher.dart';

/// Opens an http(s) URL in the external browser.
///
/// [canLaunchUrl] returns false for web links on Android 11+ when the
/// manifest does not declare a VIEW query, even when a browser can open
/// the URL. [launchUrl] is the result that matches what the user sees.
Future<bool> launchExternalHttpUrl(String rawUrl) async {
  final trimmed = rawUrl.trim();
  if (trimmed.isEmpty) return false;

  final withScheme =
      trimmed.startsWith('http://') || trimmed.startsWith('https://')
      ? trimmed
      : 'https://$trimmed';

  final uri = Uri.tryParse(withScheme);
  if (uri == null ||
      (uri.scheme != 'http' && uri.scheme != 'https') ||
      uri.host.isEmpty) {
    return false;
  }

  return launchUrl(uri, mode: LaunchMode.externalApplication);
}
