import 'package:flutter/material.dart';

import 'about_screen.dart';
import 'list_view.dart';
import 'map_view.dart';
import 'models.dart';
import 'spot_screen.dart';
import 'store.dart';
import 'sun.dart';
import 'theme.dart';

const everything = 'Tudo', savedOnes = 'Guardados', lightNowFilter = 'Boa luz agora';

/// One set of places, one filter, seen as a map or as a list.
class Home extends StatefulWidget {
  const Home({super.key, required this.city, required this.store});

  final City city;
  final Store store;

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  String _filter = everything;
  bool _list = false;
  late Spot _selected = widget.city.spots.first;

  List<Spot> _matching(String filter) {
    final now = DateTime.now();
    return [
      for (final s in widget.city.spots)
        if (switch (filter) {
          everything => true,
          savedOnes => widget.store.saved.contains(s.id),
          lightNowFilter => goodLightNow(s.light, now, s.position),
          _ => s.category == filter,
        })
          s
    ];
  }

  Future<void> _open(List<Spot> spots, Spot spot) async {
    setState(() => _selected = spot);
    final last = await Navigator.of(context).push<Spot>(PageRouteBuilder(
      transitionDuration: motion(context, 220),
      reverseTransitionDuration: motion(context, 220),
      pageBuilder: (_, _, _) => SpotScreen(
          spots: spots,
          first: spot,
          store: widget.store,
          onShow: (s) => setState(() => _selected = s)),
      transitionsBuilder: (_, animation, _, child) {
        final t = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return FadeTransition(
            opacity: t,
            child: AnimatedBuilder(
                animation: t,
                child: child,
                builder: (_, child) =>
                    Transform.translate(offset: Offset(0, 24 * (1 - t.value)), child: child)));
      },
    ));
    if (last != null && mounted) setState(() => _selected = last);
  }

  Future<void> _chooseFilter() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(),
      backgroundColor: context.look.surface,
      elevation: 0,
      isScrollControlled: true,
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.8),
      builder: (_) => _FilterSheet(
          current: _filter, count: (f) => _matching(f).length),
    );
    if (choice == null || !mounted) return;
    if (choice == _FilterSheet.about) {
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => AboutScreen(city: widget.city)));
    } else {
      setState(() => _filter = choice);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: ListenableBuilder(
          listenable: widget.store,
          builder: (context, _) {
            final look = context.look;
            final spots = _matching(_filter);
            final selected = spots.contains(_selected) ? _selected : spots.firstOrNull;
            final word = context.strong.copyWith(color: look.onBand);
            return Column(children: [
              Band(children: [
                Text(widget.city.name,
                    style: context.heading(24).copyWith(color: look.onBand)),
                const SizedBox(width: 16),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Semantics(
                      button: true,
                      label: 'Filtro: $_filter',
                      excludeSemantics: true,
                      onTap: _chooseFilter,
                      child: InkWell(
                        onTap: _chooseFilter,
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            if (_filter != everything) const SunMark(),
                            Flexible(
                                child: Text(_filter,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: word)),
                            const SizedBox(width: 8),
                            CustomPaint(
                                size: const Size(10, 6), painter: _Triangle(look.onBand)),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => setState(() => _list = !_list),
                  child: Container(
                      constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      alignment: Alignment.center,
                      child: Text(_list ? 'Mapa' : 'Lista', style: word)),
                ),
              ]),
              Expanded(
                child: Stack(fit: StackFit.expand, children: [
                  MapPane(
                    key: ValueKey(widget.city.id),
                    city: widget.city,
                    store: widget.store,
                    spots: spots,
                    selected: selected,
                    filter: _filter,
                    onSelect: (s) => setState(() => _selected = s),
                    onOpen: (s) => _open(spots, s),
                  ),
                  AnimatedSwitcher(
                    duration: motion(context, 180),
                    child: _list
                        ? SpotList(
                            key: ValueKey(_filter),
                            spots: spots,
                            store: widget.store,
                            at: widget.city.center,
                            onOpen: _open)
                        : const SizedBox.shrink(),
                  ),
                ]),
              ),
            ]);
          },
        ),
      );
}

class _Triangle extends CustomPainter {
  _Triangle(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
      Path()
        ..lineTo(size.width, 0)
        ..lineTo(size.width / 2, size.height)
        ..close(),
      Paint()..color = color);

  @override
  bool shouldRepaint(_Triangle old) => old.color != color;
}

class _FilterSheet extends StatelessWidget {
  const _FilterSheet({required this.current, required this.count});

  static const about = 'Sobre o Enquadra';

  final String current;
  final int Function(String) count;

  @override
  Widget build(BuildContext context) => ListView(
        shrinkWrap: true,
        padding: EdgeInsets.only(
            top: 8, bottom: 8 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          for (final f in [everything, savedOnes, lightNowFilter]) ..._row(context, f),
          const SizedBox(height: 12),
          for (final f in categories) ..._row(context, f),
          const SizedBox(height: 12),
          ..._row(context, about),
        ],
      );

  List<Widget> _row(BuildContext context, String f) {
    final n = f == about ? null : count(f);
    final enabled = n != 0;
    return [
      Semantics(
        button: true,
        enabled: enabled,
        selected: f == current,
        child: InkWell(
          onTap: enabled ? () => Navigator.of(context).pop(f) : null,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(children: [
              SizedBox(width: 18, child: f == current ? const SunMark() : null),
              Expanded(
                  child: Text(f,
                      style: context.body.copyWith(
                          color: enabled ? null : context.look.soft,
                          fontWeight: f == current ? FontWeight.w500 : null))),
              if (n != null) Text('$n', style: context.second),
            ]),
          ),
        ),
      ),
      if (f == savedOnes && !enabled)
        Padding(
            padding: const EdgeInsets.fromLTRB(38, 0, 20, 10),
            child: Text('Para guardar um sítio, abre-o e toca em Guardar.',
                style: context.second)),
    ];
  }
}
