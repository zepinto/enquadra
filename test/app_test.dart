import 'dart:io';

import 'package:enquadra/list_view.dart';
import 'package:enquadra/main.dart';
import 'package:enquadra/models.dart';
import 'package:enquadra/store.dart';
import 'package:enquadra/sun.dart';
import 'package:enquadra/theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The real fonts, so that overflows are the ones a phone would have.
  setUpAll(() async {
    for (final (family, files) in [
      ('Barlow', ['Barlow-Regular', 'Barlow-Medium']),
      ('Barlow Semi Condensed', ['BarlowSemiCondensed-SemiBold']),
    ]) {
      final loader = FontLoader(family);
      for (final f in files) {
        loader.addFont(rootBundle.load('assets/fonts/$f.ttf'));
      }
      await loader.load();
    }
  });

  const porto = LatLng(41.15, -8.61);

  test('every city file is complete', () async {
    for (final file in cityFiles) {
      final city = await City.load(file);
      expect({for (final s in city.spots) s.id}.length, city.spots.length);
      for (final s in city.spots) {
        expect(File(s.photo.file).existsSync(), isTrue, reason: s.id);
        expect(categories, contains(s.category), reason: s.id);
        expect(lightGroups.values.expand((l) => l), contains(s.light), reason: s.id);
        expect(const Distance().as(LengthUnit.Kilometer, city.center, s.position), lessThan(15),
            reason: s.id);
        expect(s.heading ?? 0, inInclusiveRange(0, 360), reason: s.id);
        expect(s.headingDeduced && s.heading == null, isFalse, reason: s.id);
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

  for (final (size, scale) in [(const Size(360, 640), 1.0), (const Size(360, 640), 1.6), (const Size(412, 915), 1.3)]) {
    testWidgets('filter, open, save and list at $size, text x$scale', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      SharedPreferences.setMockInitialValues({});
      final city = (await tester.runAsync(() => City.load(cityFiles.first)))!;
      final store = Store(await SharedPreferences.getInstance());
      await tester.pumpWidget(EnquadraApp(city: city, store: store));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tudo'));
      await tester.pumpAndSettle();
      expect(find.text('Para guardar um sítio, abre-o e toca em Guardar.'), findsOneWidget);
      await tester.ensureVisible(find.text('Azulejos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Azulejos'));
      await tester.pumpAndSettle();
      final tiles = [for (final s in city.spots) if (s.category == 'Azulejos') s];

      await tester.tap(find.text(tiles.first.name));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(store.saved, {tiles.first.id});
      await tester.tap(find.byType(BackArrow));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lista'));
      await tester.pumpAndSettle();
      expect(find.text('Mapa'), findsOneWidget);
      expect(find.byType(GroupHeading), findsWidgets);
    });
  }
}
