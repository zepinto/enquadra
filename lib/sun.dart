import 'dart:math';

import 'package:latlong2/latlong.dart';

/// Sun position (low-precision almanac formulas, good to a fraction of a degree).
({double altitude, double azimuth}) sunAt(DateTime time, LatLng at) {
  const rad = pi / 180;
  final d = time.toUtc().difference(DateTime.utc(2000, 1, 1, 12)).inSeconds / 86400;
  final g = (357.529 + 0.98560028 * d) * rad;
  final lambda = (280.459 + 0.98564736 * d + 1.915 * sin(g) + 0.020 * sin(2 * g)) * rad;
  final e = (23.439 - 0.00000036 * d) * rad;
  final ra = atan2(cos(e) * sin(lambda), cos(lambda));
  final dec = asin(sin(e) * sin(lambda));
  final sidereal = (280.46062 + 360.98564737 * d + at.longitude) * rad;
  final h = sidereal - ra;
  final lat = at.latitude * rad;
  final alt = asin(sin(lat) * sin(dec) + cos(lat) * cos(dec) * cos(h));
  final az = atan2(-sin(h), tan(dec) * cos(lat) - sin(lat) * cos(h));
  return (altitude: alt / rad, azimuth: (az / rad + 360) % 360);
}

/// Sunrise and sunset of the local day of [day], in the phone's time zone.
({DateTime? rise, DateTime? set}) sunTimes(DateTime day, LatLng at) {
  const horizon = -0.833;
  DateTime? rise, set;
  final start = DateTime(day.year, day.month, day.day);
  var before = sunAt(start, at).altitude;
  for (var m = 1; m <= 1440; m++) {
    final t = start.add(Duration(minutes: m));
    final now = sunAt(t, at).altitude;
    if (before < horizon && now >= horizon) rise = t;
    if (before >= horizon && now < horizon) set = t;
    before = now;
  }
  return (rise: rise, set: set);
}

/// What the light is like now, looking towards [heading] from [at].
String lightNow(DateTime time, LatLng at, double? heading) {
  final sun = sunAt(time, at);
  if (sun.altitude < -6) return 'É noite';
  if (sun.altitude < -0.833) return 'Hora azul';
  final golden = sun.altitude < 6 ? 'Hora dourada, ' : '';
  if (heading == null) return golden.isEmpty ? 'O sol está alto' : 'Hora dourada';
  final off = ((sun.azimuth - heading + 540) % 360 - 180).abs();
  final side = off < 60
      ? 'sol de frente'
      : off > 120
          ? 'sol pelas costas'
          : 'sol de lado';
  return golden.isEmpty ? side[0].toUpperCase() + side.substring(1) : golden + side;
}

/// Whether the best light of a spot (its `light` in the city file) is on now.
bool goodLightNow(String light, DateTime time, LatLng at) {
  final (altitude: a, azimuth: z) = sunAt(time, at);
  final morning = z < 180;
  return switch (light) {
    'Antes do nascer do sol' => morning && a >= -8 && a < 0,
    'Nascer do sol' => morning && a >= -1 && a < 8,
    'Manhã' => a >= 5 && z < 150,
    'Manhã a meio do dia' => a >= 8 && z < 200,
    'Meio do dia' => a > 0 && z >= 150 && z <= 210,
    'Tarde' => a >= 8 && z > 190,
    'Fim da tarde' => !morning && a >= 3 && a < 20,
    'Pôr do sol' => !morning && a >= -1 && a < 8,
    'Depois do pôr do sol' => !morning && a >= -10 && a < 0,
    _ => a > 0,
  };
}
