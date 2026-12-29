import 'package:flutter/material.dart';

import 'about_screen.dart';
import 'detail_screen.dart';
import 'models.dart';
import 'store.dart';

/// All the photos, or only the saved ones; nearest first once the position is known.
class GalleryScreen extends StatelessWidget {
  const GalleryScreen(
      {super.key, required this.city, required this.store, this.savedOnly = false});

  final City city;
  final Store store;
  final bool savedOnly;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final spots = [
            for (final s in city.spots)
              if (!savedOnly || store.saved.contains(s.id)) s
          ];
          if (store.position != null) {
            spots.sort((a, b) =>
                store.distanceTo(a.position)!.compareTo(store.distanceTo(b.position)!));
          }
          return Scaffold(
            appBar: AppBar(
              title: Text(savedOnly ? 'Guardadas' : city.name),
              actions: [
                IconButton(
                  tooltip: 'Sobre',
                  icon: const Icon(Icons.info_outline),
                  onPressed: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => AboutScreen(city: city))),
                ),
              ],
            ),
            body: spots.isEmpty
                ? const Center(
                    child: Padding(
                        padding: EdgeInsets.all(40),
                        child: Text(
                            'Ainda não guardaste nenhum sítio. Abre uma foto e toca no marcador.',
                            textAlign: TextAlign.center)))
                : GridView.builder(
                    padding: const EdgeInsets.all(8),
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 260,
                        mainAxisExtent: 230,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8),
                    itemCount: spots.length,
                    itemBuilder: (context, i) => _Tile(spot: spots[i], store: store),
                  ),
          );
        },
      );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.spot, required this.store});

  final Spot spot;
  final Store store;

  @override
  Widget build(BuildContext context) {
    final d = store.distanceTo(spot.position);
    return Material(
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: Stack(fit: StackFit.expand, children: [
        Image.asset(spot.photo.file,
            fit: BoxFit.cover, cacheWidth: 600, excludeFromSemantics: true),
        const DecoratedBox(
            decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.center,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xD9000000)]))),
        Positioned(
          left: 12,
          right: 12,
          bottom: 10,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(spot.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600, height: 1.2)),
            Text(d == null ? spot.area : '${spot.area}, a ${formatDistance(d)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 12)),
          ]),
        ),
        Material(
            color: Colors.transparent,
            child: InkWell(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => DetailScreen(spot: spot, store: store))))),
      ]),
    );
  }
}
