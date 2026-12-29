import 'dart:io';

import 'package:enquadra/main.dart';
import 'package:enquadra/models.dart';
import 'package:enquadra/store.dart';
import 'package:enquadra/sun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const porto = LatLng(41.15, -8.61);

  test('every city file is complete', () async {
    for (final file in cityFiles) {
      final city = await City.load(file);
      expect({for (final s in city.spots) s.id}.length, city.spots.length);
      for (final s in city.spots) {
        expect(File(s.photo.file).existsSync(), isTrue, reason: s.id);
        expect(categoryIcons, contains(s.category), reason: s.id);
        expect(const Distance().as(LengthUnit.Kilometer, city.center, s.position), lessThan(15),
            reason: s.id);
        expect(s.photo.author, isNotEmpty, reason: s.id);
        expect(s.photo.licenseUrl, startsWith('http'), reason: s.id);
      }
    }
  });

  test('sun in Porto', () {
    // Noon at the June solstice: 90 - 41.15 + 23.44 degrees high, due south.
    final noon = sunAt(DateTime.utc(2026, 6, 21, 12, 36), porto);
    expect(noon.altitude, closeTo(72.3, 0.3));
    expect(noon.azimuth, closeTo(180, 2));
    // Summer sunset is north of west, winter sunset south of west.
    expect(sunAt(DateTime.utc(2026, 6, 21, 20, 10), porto).altitude, closeTo(-0.8, 0.6));
    expect(sunAt(DateTime.utc(2026, 6, 21, 20, 10), porto).azimuth, closeTo(302, 2));
    expect(sunAt(DateTime.utc(2026, 12, 21, 17, 9), porto).azimuth, closeTo(238, 2));
  });

  test('light relative to the camera', () {
    final noon = DateTime.utc(2026, 6, 21, 12, 36);
    expect(lightNow(noon, porto, 180), 'Sol de frente');
    expect(lightNow(noon, porto, 0), 'Sol pelas costas');
    expect(lightNow(noon, porto, 90), 'Sol de lado');
    expect(lightNow(DateTime.utc(2026, 6, 21, 1), porto, 90), 'É noite');
  });

  testWidgets('filter, open a spot and save it', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final city = (await tester.runAsync(() => City.load(cityFiles.first)))!;
    final store = Store(await SharedPreferences.getInstance());
    await tester.pumpWidget(EnquadraApp(city: city, store: store));
    await tester.pump();
    await tester.tap(find.text('Miradouros'));
    await tester.pumpAndSettle();
    final first = city.spots.firstWhere((s) => s.category == 'Miradouros');
    await tester.tap(find.text(first.name));
    await tester.pumpAndSettle();
    expect(find.text(first.description), findsOneWidget);
    await tester.tap(find.byTooltip('Guardar'));
    await tester.pumpAndSettle();
    expect(store.saved, {first.id});
  });
}
