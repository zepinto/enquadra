import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'detail_screen.dart';
import 'main.dart';
import 'models.dart';
import 'store.dart';

/// Mutes the map's colours (45% saturation, slightly lighter) so the photos stand out.
const _softMap = ColorFilter.matrix([
  0.567, 0.393, 0.040, 0, 12, //
  0.117, 0.843, 0.040, 0, 12, //
  0.117, 0.393, 0.490, 0, 12, //
  0, 0, 0, 1, 0, //
]);

class MapScreen extends StatefulWidget {
  const MapScreen({super.key, required this.city, required this.store});

  final City city;
  final Store store;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _map = MapController();
  final _pages = PageController(viewportFraction: 0.88);
  String? _category;
  bool _locating = false;
  late Spot _selected = widget.city.spots.first;

  List<Spot> get _spots => [
        for (final s in widget.city.spots)
          if (_category == null || s.category == _category) s
      ];

  @override
  void dispose() {
    _map.dispose();
    _pages.dispose();
    super.dispose();
  }

  void _filter(String? category) {
    setState(() {
      _category = category;
      _selected = _spots.first;
    });
    if (_pages.hasClients) _pages.jumpToPage(0);
    _map.fitCamera(CameraFit.coordinates(
        coordinates: [for (final s in _spots) s.position],
        maxZoom: 16,
        padding: const EdgeInsets.fromLTRB(50, 130, 50, 190)));
  }

  void _tapMarker(Spot s) {
    if (s == _selected) return _open(s);
    setState(() => _selected = s);
    _pages.jumpToPage(_spots.indexOf(s));
  }

  void _swipe(int page) {
    final s = _spots[page];
    if (s == _selected) return;
    setState(() => _selected = s);
    _map.move(s.position, max(_map.camera.zoom, 15));
  }

  void _open(Spot s) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => DetailScreen(spot: s, store: widget.store)));

  Future<void> _locate() async {
    setState(() => _locating = true);
    final problem = await widget.store.locate();
    if (!mounted) return;
    setState(() => _locating = false);
    if (problem == null) {
      _map.move(widget.store.position!, 15.5);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(problem)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final spots = _spots;
    return Stack(children: [
      FlutterMap(
        mapController: _map,
        options: MapOptions(
          initialCenter: widget.city.center,
          initialZoom: widget.city.zoom,
          minZoom: 10,
          maxZoom: 19,
          interactionOptions:
              const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'io.github.zepinto.enquadra',
            maxNativeZoom: 19,
            tileBuilder: (_, tile, _) => ColorFiltered(colorFilter: _softMap, child: tile),
          ),
          _SpotLayer(spots: spots, selected: _selected, onTap: _tapMarker),
          ListenableBuilder(
            listenable: widget.store,
            builder: (_, _) => MarkerLayer(markers: [
              if (widget.store.position case final p?)
                Marker(
                    point: p,
                    width: 22,
                    height: 22,
                    child: Container(
                        decoration: BoxDecoration(
                            color: const Color(0xFF2E8BFF),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                            boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black38)]))),
            ]),
          ),
        ],
      ),
      SafeArea(
        child: Column(children: [
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final c in [null, ...widget.city.categories])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      avatar: c == null || _category == c ? null : Icon(categoryIcons[c]),
                      label: Text(c ?? 'Tudo'),
                      selected: _category == c,
                      elevation: 2,
                      backgroundColor: colors.surface,
                      onSelected: (_) => _filter(c),
                    ),
                  ),
              ],
            ),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              InkWell(
                onTap: () => launchUrl(Uri.parse('https://www.openstreetmap.org/copyright')),
                child: Container(
                  color: colors.surface.withValues(alpha: 0.85),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  child: Text('© OpenStreetMap', style: Theme.of(context).textTheme.labelSmall),
                ),
              ),
              const Spacer(),
              FloatingActionButton.small(
                tooltip: 'A minha posição',
                onPressed: _locating ? null : _locate,
                child: _locating
                    ? const SizedBox.square(
                        dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.my_location),
              ),
            ]),
          ),
          SizedBox(
            height: 132,
            child: PageView.builder(
              controller: _pages,
              itemCount: spots.length,
              onPageChanged: _swipe,
              itemBuilder: (_, i) => _SpotCard(
                  spot: spots[i], store: widget.store, onTap: () => _open(spots[i])),
            ),
          ),
        ]),
      ),
    ]);
  }
}

/// Photos on the map. Where they would cover each other only the first keeps its
/// photo and the others become dots, until the map is zoomed in.
class _SpotLayer extends StatelessWidget {
  const _SpotLayer({required this.spots, required this.selected, required this.onTap});

  final List<Spot> spots;
  final Spot selected;
  final void Function(Spot) onTap;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final placed = <Offset>[];
    final dots = <Marker>[], photos = <Marker>[];
    for (final s in [selected, ...spots.where((s) => s != selected)]) {
      final at = camera.latLngToScreenOffset(s.position);
      final big = s == selected || placed.every((p) => (p - at).distance > 54);
      if (big) placed.add(at);
      final size = s == selected ? 116.0 : (big ? 88.0 : 30.0);
      (big ? photos : dots).add(Marker(
        key: ValueKey(s.id),
        point: s.position,
        width: size,
        height: size,
        child: _SpotMarker(
            spot: s, big: big, selected: s == selected, onTap: () => onTap(s)),
      ));
    }
    return MarkerLayer(markers: [...dots, ...photos.reversed]);
  }
}

class _SpotMarker extends StatelessWidget {
  const _SpotMarker(
      {required this.spot, required this.big, required this.selected, required this.onTap});

  final Spot spot;
  final bool big, selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final diameter = selected ? 58.0 : (big ? 44.0 : 14.0);
    final ring = selected ? sunYellow : Colors.white;
    return Stack(alignment: Alignment.center, children: [
      if (big && spot.heading != null)
        Positioned.fill(
            child: IgnorePointer(child: CustomPaint(painter: _ConePainter(spot.heading!, selected)))),
      Semantics(
        button: true,
        label: spot.name,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(big ? 0 : 8),
            child: Container(
              width: diameter,
              height: diameter,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: azulejo,
                border: Border.all(color: ring, width: selected ? 4 : (big ? 3 : 2)),
                boxShadow: const [BoxShadow(blurRadius: 5, color: Colors.black45)],
              ),
              child: big
                  ? ClipOval(
                      child: Image.asset(spot.photo.file,
                          fit: BoxFit.cover, cacheWidth: 200, excludeFromSemantics: true))
                  : null,
            ),
          ),
        ),
      ),
    ]);
  }
}

/// The field of view: which way the camera pointed.
class _ConePainter extends CustomPainter {
  _ConePainter(this.heading, this.selected);

  final double heading;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    const spread = 56 * pi / 180;
    final rect = Offset.zero & size;
    final color = selected ? sunYellow : azulejo;
    canvas.drawArc(
        rect,
        (heading - 90) * pi / 180 - spread / 2,
        spread,
        true,
        Paint()
          ..shader = RadialGradient(
              colors: [color, color.withValues(alpha: selected ? 0.55 : 0.4)]).createShader(rect));
  }

  @override
  bool shouldRepaint(_ConePainter old) => old.heading != heading || old.selected != selected;
}

class _SpotCard extends StatelessWidget {
  const _SpotCard({required this.spot, required this.store, required this.onTap});

  final Spot spot;
  final Store store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(5, 8, 5, 12),
      clipBehavior: Clip.antiAlias,
      elevation: 4,
      child: InkWell(
        onTap: onTap,
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
              width: 112,
              child: Image.asset(spot.photo.file,
                  fit: BoxFit.cover, cacheWidth: 400, excludeFromSemantics: true)),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Flexible(
                        child: Text(spot.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600))),
                    const SizedBox(height: 4),
                    ListenableBuilder(
                      listenable: store,
                      builder: (_, _) {
                        final d = store.distanceTo(spot.position);
                        return Text(d == null ? spot.area : '${spot.area}, a ${formatDistance(d)}',
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodySmall);
                      },
                    ),
                    Text('Melhor luz: ${spot.light.toLowerCase()}',
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodySmall),
                  ]),
            ),
          ),
        ]),
      ),
    );
  }
}
