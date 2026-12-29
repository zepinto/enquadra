import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

/// Cities shipped with the app. A new city is a new file in assets/cities
/// (and its photos in assets/photos), listed here.
const cityFiles = ['assets/cities/porto.json'];

const categoryIcons = <String, IconData>{
  'Miradouros': Icons.landscape_outlined,
  'Rio e pontes': Icons.directions_boat_outlined,
  'Azulejos': Icons.grid_view_outlined,
  'Arquitetura': Icons.account_balance_outlined,
  'Ruas': Icons.signpost_outlined,
  'Interiores': Icons.meeting_room_outlined,
  'Mar': Icons.waves_outlined,
};

class Photo {
  Photo.fromJson(Map<String, dynamic> j)
      : file = j['file'],
        author = j['author'],
        license = j['license'],
        licenseUrl = j['licenseUrl'],
        source = j['source'],
        date = j['date'];

  final String file, author, license, licenseUrl, source, date;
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
        light = j['light'],
        description = j['description'],
        tip = j['tip'],
        photo = Photo.fromJson(j['photo']);

  final String id, name, area, category, light, description, tip;
  final LatLng position;

  /// Where the camera pointed, degrees from north; null when not recorded.
  final double? heading;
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

  List<String> get categories =>
      [for (final c in categoryIcons.keys) if (spots.any((s) => s.category == c)) c];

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
