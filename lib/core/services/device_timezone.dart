import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// IANA timezone name matching the device's clock (e.g. "Europe/Paris"),
/// or null if none could be found. Used for reminders and sent to the server
/// so "today" follows the user's own day.
///
/// No native plugin: Flutter doesn't expose the IANA name, so we compare the
/// device's UTC offset on the 15th of each of the next 12 months (this captures
/// daylight-saving rules) with every region in the `timezone` database. Several
/// regions can share the same rules (Paris, Berlin, Madrid...): they behave
/// identically, so the first one alphabetically is used.
Future<String?> deviceTimezone() async {
  if (_cached != null) return _cached;
  try {
    if (!_databaseLoaded) {
      tz_data.initializeTimeZones();
      _databaseLoaded = true;
    }
    return _cached = _matchingZoneName();
  } catch (_) {
    return null;
  }
}

String? _cached;
bool _databaseLoaded = false;

const List<String> _regions = ['Africa/', 'America/', 'Asia/', 'Atlantic/', 'Australia/', 'Europe/', 'Indian/', 'Pacific/'];

String? _matchingZoneName() {
  final now = DateTime.now();
  final samples = [for (var m = 0; m < 12; m++) DateTime(now.year, now.month + m, 15, 12)];
  final wanted = [for (final d in samples) d.timeZoneOffset];
  final instants = [for (final d in samples) d.toUtc()];

  final matches = <String>[];
  for (final entry in tz.timeZoneDatabase.locations.entries) {
    if (!_regions.any(entry.key.startsWith)) continue;
    var same = true;
    for (var i = 0; i < instants.length; i++) {
      if (tz.TZDateTime.from(instants[i], entry.value).timeZoneOffset != wanted[i]) {
        same = false;
        break;
      }
    }
    if (same) matches.add(entry.key);
  }

  if (matches.isEmpty) return null;
  matches.sort();
  return matches.first;
}
