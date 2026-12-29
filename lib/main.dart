import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'home.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
        ['Barlow'], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  final city = await City.load(cityFiles.first);
  runApp(EnquadraApp(city: city, store: Store(await SharedPreferences.getInstance())));
}

class EnquadraApp extends StatelessWidget {
  const EnquadraApp({super.key, required this.city, required this.store});

  final City city;
  final Store store;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Enquadra',
        debugShowCheckedModeBanner: false,
        theme: themeFrom(Palette.light, Brightness.light),
        darkTheme: themeFrom(Palette.dark, Brightness.dark),
        locale: const Locale('pt', 'PT'),
        supportedLocales: const [Locale('pt', 'PT')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light.copyWith(
              statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.transparent),
          child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.6, child: child!),
        ),
        home: Home(city: city, store: store),
      );
}
