import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '/widgets/app_snackbar.dart';
import 'external_url.dart';

/// Opens the phone dialer.
Future<void> callPhone(String phone) async {
  final uri = Uri(
    scheme: 'tel',
    path: phone.replaceAll(RegExp(r'[^0-9+]'), ''),
  );
  await _open(() => launchUrl(uri), 'Could not open the phone app'.tr);
}

/// Opens the address in the maps app.
Future<void> openMap(String address) => _open(
  () => launchExternalHttpUrl(
    Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': address,
    }).toString(),
  ),
  'Could not open maps'.tr,
);

/// Opens a pre-filled Google Calendar event.
Future<void> addToCalendar({
  required String title,
  required DateTime start,
  required DateTime end,
  String? location,
}) {
  final format = DateFormat("yyyyMMdd'T'HHmmss'Z'");
  return _open(
    () => launchExternalHttpUrl(
      Uri.https('calendar.google.com', '/calendar/render', {
        'action': 'TEMPLATE',
        'text': title,
        'dates':
            '${format.format(start.toUtc())}/${format.format(end.toUtc())}',
        'location': ?location,
      }).toString(),
    ),
    'Could not open the calendar'.tr,
  );
}

Future<void> _open(Future<bool> Function() launch, String message) async {
  var opened = false;
  try {
    opened = await launch();
  } catch (_) {
    // Nothing on the phone can handle the link
  }
  if (!opened) AppSnackBar.error(title: 'Error'.tr, message: message);
}
