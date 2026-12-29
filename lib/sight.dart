import 'dart:math';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import 'sun.dart';
import 'theme.dart';

/// Unit vector on screen for a compass direction, north up.
Offset towards(double degrees) {
  final a = (degrees - 90) * pi / 180;
  return Offset(cos(a), sin(a));
}

void _sightLine(Canvas canvas, Offset from, double heading, double length, Color color,
    double width, Color? casing) {
  final d = towards(heading);
  final end = from + d * length;
  final side = Offset(-d.dy, d.dx) * 5;
  for (final (c, w) in [if (casing != null) (casing, width + 3.0), (color, width)]) {
    final p = Paint()
      ..color = c
      ..strokeWidth = w
      ..strokeCap = casing != null && c == casing ? StrokeCap.square : StrokeCap.butt;
    canvas.drawLine(from, end, p);
    canvas.drawLine(end - side, end + side, p);
  }
}

/// A spot on the map: where to stand and, as a line, where to look. The selected
/// spot also has a dashed line towards the sun.
class SightPainter extends CustomPainter {
  SightPainter(
      {required this.look,
      required this.heading,
      required this.length,
      required this.showLine,
      required this.small,
      required this.selected,
      required this.saved,
      required this.sunAzimuth});

  final Palette look;
  final double? heading, sunAzimuth;
  final double length;
  final bool showLine, small, selected, saved;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;

    if (sunAzimuth case final z?) {
      final d = towards(z);
      canvas.drawLine(c, c + d * 44, stroke(look.surface, 6));
      for (var r = 10.0; r < 44; r += 10) {
        canvas.drawLine(c + d * r, c + d * min(r + 6, 44), stroke(look.sun, 3));
      }
      // Open, so that it is not taken for another spot.
      canvas.drawCircle(c + d * 50, 5, stroke(look.surface, 6));
      canvas.drawCircle(c + d * 50, 5, stroke(look.sun, 3));
    }
    if (showLine) {
      if (heading case final h?) {
        _sightLine(canvas, c, h, length, look.ink, selected ? 3 : 2.5, look.surface);
      } else if (selected) {
        canvas.drawCircle(c, 17, stroke(look.surface, 4));
        canvas.drawCircle(c, 17, stroke(look.ink, 1.5));
      }
    }
    final r = selected ? 8.0 : (small ? 4.5 : 5.0);
    canvas.drawCircle(c, r + 2, Paint()..color = look.surface);
    canvas.drawCircle(c, r, Paint()..color = selected || saved ? look.sun : look.ink);
    if (selected || saved) canvas.drawCircle(c, r, stroke(look.ink, selected ? 2.5 : 2));
  }

  @override
  bool shouldRepaint(SightPainter old) =>
      old.look != look ||
      old.length != length ||
      old.showLine != showLine ||
      old.small != small ||
      old.selected != selected ||
      old.saved != saved ||
      old.sunAzimuth != sunAzimuth;
}

/// Plan view of a spot: the sight line inside the sun's path of today.
class SunDiagram extends CustomPainter {
  SunDiagram(
      {required this.look, required this.heading, required this.at, required this.now});

  final Palette look;
  final double? heading;
  final LatLng at;
  final DateTime now;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.height / 2 - 24;
    Paint stroke(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    void label(String text, Offset center) {
      final t = TextPainter(
          text: TextSpan(
              text: text, style: TextStyle(fontFamily: 'Barlow', fontSize: 14, color: look.soft)),
          textDirection: TextDirection.ltr)
        ..layout();
      t.paint(canvas, center - Offset(t.width / 2, t.height / 2));
      t.dispose();
    }

    canvas.drawCircle(c, r, stroke(look.rule, 1.5));
    canvas.drawLine(c - Offset(0, r - 5), c - Offset(0, r + 5), stroke(look.soft, 1.5));
    label('N', c - Offset(0, r + 17));

    final times = sunTimes(now, at);
    if (times.rise != null && times.set != null) {
      final a = sunAt(times.rise!, at).azimuth, b = sunAt(times.set!, at).azimuth;
      canvas.drawArc(Rect.fromCircle(center: c, radius: r), (a - 90) * pi / 180,
          (b - a) * pi / 180, false, stroke(look.sun, 7));
      String clock(DateTime t) => '${t.hour}:${t.minute.toString().padLeft(2, '0')}';
      label(clock(times.rise!), c + towards(a) * (r + 24));
      label(clock(times.set!), c + towards(b) * (r + 24));
      for (final hour in [9, 12, 15, 18]) {
        final sun = sunAt(DateTime(now.year, now.month, now.day, hour), at);
        if (sun.altitude < 0) continue;
        final d = towards(sun.azimuth);
        canvas.drawLine(c + d * (r - 5), c + d * (r + 5), stroke(look.ink, 2));
        // Near sunrise and sunset their times take the place of the hour.
        if (sun.azimuth - a > 18 && b - sun.azimuth > 18) label('$hour', c + d * (r + 15));
      }
    }
    if (heading case final h?) _sightLine(canvas, c, h, r + 6, look.ink, 4, null);
    canvas.drawCircle(c, 6, Paint()..color = look.ink);
    final sun = sunAt(now, at);
    if (sun.altitude > -0.833) {
      final p = c + towards(sun.azimuth) * r;
      canvas.drawCircle(p, 9, Paint()..color = look.sun);
      canvas.drawCircle(p, 9, stroke(look.ink, 1.5));
    }
  }

  @override
  bool shouldRepaint(SunDiagram old) =>
      old.look != look || old.heading != heading || old.at != at || old.now != now;
}
