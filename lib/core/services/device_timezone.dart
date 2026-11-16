import 'package:flutter_timezone/flutter_timezone.dart';

/// IANA name of the device's timezone (e.g. "Europe/Paris"), or null when it
/// can't be read.
///
/// `flutter_timezone` returns a plain String up to v4 and a `TimezoneInfo`
/// object from v5, so the result is handled dynamically to work with both.
Future<String?> deviceTimezone() async {
  try {
    final dynamic info = await FlutterTimezone.getLocalTimezone();
    final dynamic id = info is String ? info : info.identifier;
    return (id is String && id.isNotEmpty) ? id : null;
  } catch (_) {
    return null;
  }
}
