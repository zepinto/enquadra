import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:url_launcher/url_launcher.dart';

import 'models.dart';
import 'sight.dart';
import 'store.dart';
import 'sun.dart';
import 'theme.dart';

class MapPane extends StatefulWidget {
  const MapPane(
      {super.key,
      required this.city,
      required this.store,
      required this.spots,
      required this.selected,
      required this.filter,
      required this.onSelect,
      required this.onOpen});

  final City city;
  final Store store;
  final List<Spot> spots;
  final Spot? selected;
  final String filter;
  final void Function(Spot) onSelect, onOpen;

  @override
  State<MapPane> createState() => _MapPaneState();
}

class _MapPaneState extends State<MapPane> {
  final _map = MapController();
  late PageController _pages = PageController(initialPage: _index);
  bool _locating = false;

  /// The page being animated to, so the pages passed on the way select nothing.
  int? _going;

  int get _index => max(0, widget.selected == null ? 0 : widget.spots.indexOf(widget.selected!));

  @override
  void didUpdateWidget(MapPane old) {
    super.didUpdateWidget(old);
    if (old.filter != widget.filter) {
      final previous = _pages;
      _going = null;
      _pages = PageController(initialPage: _index);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        previous.dispose();
        if (mounted && widget.spots.isNotEmpty) {
          _map.fitCamera(CameraFit.coordinates(
              coordinates: [for (final s in widget.spots) s.position],
              maxZoom: 16,
              padding: const EdgeInsets.all(48)));
        }
      });
    } else if (old.selected != widget.selected && widget.selected != null) {
      _show(_index);
    }
  }

  /// Follows a selection made elsewhere: a marker, the list or the spot page.
  Future<void> _show(int page) async {
    if (!_pages.hasClients || _pages.page?.round() == page) return;
    final near = (_pages.page! - page).abs() <= 1;
    final time = motion(context, 200);
    _going = page;
    if (near && time > Duration.zero) {
      await _pages.animateToPage(page, duration: time, curve: Curves.easeOut);
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_pages.hasClients) _pages.jumpToPage(page);
        _going = null;
      });
      return;
    }
    if (_going == page) _going = null;
  }

  @override
  void dispose() {
    _map.dispose();
    _pages.dispose();
    super.dispose();
  }

  void _swiped(int page) {
    if (_going != null || page >= widget.spots.length) return;
    final s = widget.spots[page];
    if (s == widget.selected) return;
    widget.onSelect(s);
    _map.move(s.position, max(_map.camera.zoom, 15));
  }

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
    final look = context.look;
    return Column(children: [
      Expanded(
        child: Stack(children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: widget.city.center,
              initialZoom: widget.city.zoom,
              minZoom: 10,
              maxZoom: 19,
              backgroundColor: look.ground,
              interactionOptions:
                  const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'io.github.zepinto.enquadra',
                maxNativeZoom: 19,
                tileBuilder: (_, tile, _) => ColorFiltered(colorFilter: look.map, child: tile),
              ),
              _Marks(
                  spots: widget.spots,
                  selected: widget.selected,
                  saved: widget.store.saved,
                  onTap: (s) => s == widget.selected ? widget.onOpen(s) : widget.onSelect(s)),
              if (widget.store.position case final p?)
                IgnorePointer(
                  child: MarkerLayer(markers: [
                    Marker(
                        point: p,
                        width: 28,
                        height: 28,
                        child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                                shape: BoxShape.circle, color: look.link.withValues(alpha: 0.2)),
                            child: Container(
                                width: 18,
                                height: 18,
                                decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: look.link,
                                    border: Border.all(color: Colors.white, width: 3))))),
                  ]),
                ),
            ],
          ),
          Positioned(
            left: 8,
            bottom: 0,
            child: Semantics(
              link: true,
              child: InkWell(
                onTap: () => launchUrl(Uri.parse('https://www.openstreetmap.org/copyright')),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  alignment: Alignment.bottomLeft,
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                      color: look.surface.withValues(alpha: 0.85),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      child: Text('© OpenStreetMap',
                          style: context.small.copyWith(color: look.ink))),
                ),
              ),
            ),
          ),
          Positioned(
            right: 12,
            bottom: 12,
            child: Tooltip(
              message: 'A minha posição',
              child: Semantics(
                button: true,
                child: Material(
                  color: look.surface,
                  shape: Border.all(color: look.ink, width: 1.5),
                  child: InkWell(
                    onTap: _locating ? null : _locate,
                    child: SizedBox.square(
                      dimension: 48,
                      child: Center(
                        child: Container(
                          width: _locating ? 20 : 12,
                          height: _locating ? 20 : 12,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _locating ? null : look.link,
                              border: _locating ? Border.all(color: look.link, width: 2) : null),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
      _panel(context),
    ]);
  }

  Widget _panel(BuildContext context) {
    final look = context.look;
    final narrow = MediaQuery.sizeOf(context).width < 380;
    final large = context.textScale > 1.15;
    final height = large ? 152 + 90 * (context.textScale - 1) : (narrow ? 136.0 : 152.0);
    return Container(
      decoration: BoxDecoration(
          color: look.surface, border: Border(top: BorderSide(color: look.ink, width: 2))),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: height,
          child: widget.spots.isEmpty
              ? Center(
                  child: Text(
                      widget.filter == 'Guardados'
                          ? 'Já não tens sítios guardados.'
                          : 'Nenhum sítio com boa luz a esta hora.',
                      style: context.body))
              : PageView.builder(
                  key: ValueKey(widget.filter),
                  controller: _pages,
                  itemCount: widget.spots.length,
                  onPageChanged: _swiped,
                  itemBuilder: (context, i) => _PanelPage(
                      spot: widget.spots[i],
                      store: widget.store,
                      photoHeight: narrow ? 104 : 120,
                      onTap: () => widget.onOpen(widget.spots[i])),
                ),
        ),
      ),
    );
  }
}

class _PanelPage extends StatelessWidget {
  const _PanelPage(
      {required this.spot,
      required this.store,
      required this.photoHeight,
      required this.onTap});

  final Spot spot;
  final Store store;
  final double photoHeight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final d = store.distanceTo(spot.position);
    final now = DateTime.now();
    final sunUp = sunAt(now, spot.position).altitude > -0.833;
    final light = lightNow(now, spot.position, spot.heading);
    return Semantics(
      button: true,
      label: '${spot.name}, ${spot.area}. Abrir',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
                height: photoHeight,
                width: (photoHeight * spot.photo.ratio).clamp(68, 170),
                color: context.look.backdrop,
                child: Image.asset(spot.photo.file, fit: BoxFit.contain, cacheWidth: 500)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(spot.name,
                    maxLines: 2, overflow: TextOverflow.ellipsis, style: context.heading(21)),
                const SizedBox(height: 4),
                Text(
                    [
                      spot.area,
                      if (d != null)
                        'a ${formatDistance(d)}'
                      else if (spot.heading case final h?)
                        'olha para ${compassName(h)}',
                    ].join(' · '),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: context.second),
                const SizedBox(height: 6),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(
                      child: Text(
                          sunUp
                              ? 'Agora: ${light.toLowerCase()}'
                              : 'Luz: ${spot.light.toLowerCase()}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.strong.copyWith(fontSize: 15, height: 1.25))),
                  if (context.textScale <= 1.15) ...[
                    const SizedBox(width: 8),
                    Text('Abrir',
                        style: context.strong
                            .copyWith(color: context.look.link, fontSize: 15, height: 1.25)),
                  ],
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Marks extends StatelessWidget {
  const _Marks(
      {required this.spots, required this.selected, required this.saved, required this.onTap});

  final List<Spot> spots;
  final Spot? selected;
  final Set<String> saved;
  final void Function(Spot) onTap;

  @override
  Widget build(BuildContext context) {
    final zoom = MapCamera.of(context).zoom;
    final look = context.look;
    final sun = selected == null ? null : sunAt(DateTime.now(), selected!.position);
    return MarkerLayer(markers: [
      for (final s in [...spots.where((s) => s != selected), ?selected])
        Marker(
          key: ValueKey(s.id),
          point: s.position,
          width: s == selected ? 170 : 72,
          height: s == selected ? 170 : 72,
          child: Stack(alignment: Alignment.center, children: [
            Positioned.fill(
              child: IgnorePointer(
                child: TweenAnimationBuilder(
                  tween: Tween<double>(end: s == selected ? 64 : (zoom > 17 ? 26 : 18)),
                  duration: motion(context, 160),
                  builder: (_, length, _) => CustomPaint(
                    painter: SightPainter(
                      look: look,
                      heading: s.heading,
                      length: length,
                      showLine: zoom >= 16 || s == selected,
                      small: zoom < 16,
                      selected: s == selected,
                      saved: saved.contains(s.id),
                      sunAzimuth:
                          s == selected && sun!.altitude > -0.833 ? sun.azimuth : null,
                    ),
                  ),
                ),
              ),
            ),
            Semantics(
              button: true,
              selected: s == selected,
              label: '${s.name}, ${s.area}',
              child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(s),
                  child: const SizedBox.square(dimension: 44)),
            ),
          ]),
        ),
    ]);
  }
}
