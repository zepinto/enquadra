import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'gallery_screen.dart';
import 'map_screen.dart';
import 'models.dart';
import 'store.dart';

const azulejo = Color(0xFF1D4E9C);
const sunYellow = Color(0xFFF5B82E);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final city = await City.load(cityFiles.first);
  runApp(EnquadraApp(city: city, store: Store(await SharedPreferences.getInstance())));
}

class EnquadraApp extends StatelessWidget {
  const EnquadraApp({super.key, required this.city, required this.store});

  final City city;
  final Store store;

  ThemeData _theme(Brightness b) => ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: azulejo,
          brightness: b,
          primary: b == Brightness.light ? azulejo : null,
        ),
      );

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Enquadra',
        debugShowCheckedModeBanner: false,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        locale: const Locale('pt', 'PT'),
        supportedLocales: const [Locale('pt', 'PT')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Home(city: city, store: store),
      );
}

class Home extends StatefulWidget {
  const Home({super.key, required this.city, required this.store});

  final City city;
  final Store store;

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: IndexedStack(index: _tab, children: [
          MapScreen(city: widget.city, store: widget.store),
          GalleryScreen(city: widget.city, store: widget.store),
          GalleryScreen(city: widget.city, store: widget.store, savedOnly: true),
        ]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(
                icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map), label: 'Mapa'),
            NavigationDestination(
                icon: Icon(Icons.photo_library_outlined),
                selectedIcon: Icon(Icons.photo_library),
                label: 'Fotos'),
            NavigationDestination(
                icon: Icon(Icons.bookmark_outline),
                selectedIcon: Icon(Icons.bookmark),
                label: 'Guardadas'),
          ],
        ),
      );
}
