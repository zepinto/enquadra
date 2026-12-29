import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

/// Cities shipped with the app. A new city is a new file in assets/cities
/// (and its photos in assets/photos), listed here.
const cityFiles = ['assets/cities/porto.json'];

const categories = [
  'Miradouros',
  'Rio e pontes',
  'Azulejos',
  'Arquitetura',
  'Ruas',
  'Interiores',
  'Mar',
];

/// Times of day the list is grouped by, and the `light` values in each.
const lightGroups = <String, List<String>>{
  'Ao nascer do sol': ['Antes do nascer do sol', 'Nascer do sol'],
  'De manhã': ['Manhã', 'Manhã a meio do dia'],
  'A meio do dia': ['Meio do dia'],
  'À tarde': ['Tarde', 'Fim da tarde'],
  'Ao pôr do sol': ['Pôr do sol', 'Depois do pôr do sol'],
  'A qualquer hora': ['Qualquer hora', 'Luz difusa'],
};

class Photo {
  Photo.fromJson(Map<String, dynamic> j)
      : file = j['file'],
        author = j['author'],
        license = j['license'],
        licenseUrl = j['licenseUrl'],
        source = j['source'],
        date = j['date'],
        ratio = (j['ratio'] as num? ?? 1.5).toDouble();

  final String file, author, license, licenseUrl, source, date;

  /// Width over height.
  final double ratio;
}

/// A place to stand with a camera: where the photo was taken from, not where
/// its subject is.
class Spot {
  Spot.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        name = j['name'],
        area = j['area'],
        category = j['category'],
        position = LatLng(j['lat'], j['lon']),
        heading = (j['heading'] as num?)?.toDouble(),
        headingDeduced = j['headingDeduced'] ?? false,
        light = j['light'],
        description = j['description'],
        tip = j['tip'],
        photo = Photo.fromJson(j['photo']);

  final String id, name, area, category, light, description, tip;
  final LatLng position;

  /// Where the camera pointed, degrees from north; null when not recorded.
  final double? heading;

  /// Whether [heading] was worked out from landmarks in the photo instead of
  /// recorded by its author.
  final bool headingDeduced;
  final Photo photo;
}

class City {
  City.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        name = j['name'],
        center = LatLng(j['lat'], j['lon']),
        zoom = (j['zoom'] as num).toDouble(),
        spots = [for (final s in j['spots']) Spot.fromJson(s)];

  final String id, name;
  final LatLng center;
  final double zoom;
  final List<Spot> spots;

  static Future<City> load(String file) async =>
      City.fromJson(jsonDecode(await rootBundle.loadString(file)));
}

String compassName(double degrees) {
  const names = ['norte', 'nordeste', 'este', 'sudeste', 'sul', 'sudoeste', 'oeste', 'noroeste'];
  return names[(degrees / 45).round() % 8];
}

String formatDistance(double metres) => metres < 1000
    ? '${(metres / 10).round() * 10} m'
    : '${(metres / 1000).toStringAsFixed(metres < 10000 ? 1 : 0).replaceAll('.', ',')} km';
