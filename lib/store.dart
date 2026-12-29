import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Saved spots and the phone's position.
class Store extends ChangeNotifier {
  Store(this._prefs) : saved = {...?_prefs.getStringList('saved')};

  final SharedPreferences _prefs;
  final Set<String> saved;
  LatLng? position;

  void toggleSaved(String id) {
    if (!saved.remove(id)) saved.add(id);
    _prefs.setStringList('saved', saved.toList());
    notifyListeners();
  }

  double? distanceTo(LatLng p) =>
      position == null ? null : const Distance().as(LengthUnit.Meter, position!, p);

  /// Asks for the position once. Returns a message for the person when it fails.
  Future<String?> locate() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return 'A localização do telefone está desligada.';
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return 'Sem acesso à localização. Podes dá-lo nas definições do telefone.';
      }
      final p = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(timeLimit: Duration(seconds: 20)));
      position = LatLng(p.latitude, p.longitude);
      notifyListeners();
      return null;
    } catch (_) {
      return 'Não foi possível obter a localização. Tenta de novo ao ar livre.';
    }
  }
}
