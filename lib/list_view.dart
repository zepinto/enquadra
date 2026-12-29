import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import 'models.dart';
import 'store.dart';
import 'sun.dart';
import 'theme.dart';

/// The places by the time of day their light is best, with uncropped photos.
class SpotList extends StatelessWidget {
  const SpotList(
      {super.key,
      required this.spots,
      required this.store,
      required this.at,
      required this.onOpen});

  final List<Spot> spots;
  final Store store;
  final LatLng at;

  /// Gets the places in the order shown here, so swiping follows it.
  final void Function(List<Spot>, Spot) onOpen;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final times = sunTimes(now, at);
    String clock(DateTime? t) => t == null ? '' : ', ${TimeOfDay.fromDateTime(t).format(context)}';
    final entries = <Object>[];
    for (final MapEntry(key: title, value: lights) in lightGroups.entries) {
      final group = [
        for (final s in spots)
          if (lights.contains(s.light)) s
      ];
      if (group.isEmpty) continue;
      if (store.position != null) {
        group.sort((a, b) =>
            store.distanceTo(a.position)!.compareTo(store.distanceTo(b.position)!));
      }
      final time = switch (title) {
        'Ao nascer do sol' => clock(times.rise),
        'Ao pôr do sol' => clock(times.set),
        _ => '',
      };
      entries.add((
        title: '$title$time',
        now: title != 'A qualquer hora' && lights.any((l) => goodLightNow(l, now, at)),
      ));
      entries.addAll(group);
    }
    final ordered = entries.whereType<Spot>().toList();
    return ColoredBox(
      color: context.look.ground,
      child: spots.isEmpty
          ? Center(child: Text('Não há sítios para mostrar.', style: context.body))
          : Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView.builder(
                  padding: EdgeInsets.only(bottom: MediaQuery.viewPaddingOf(context).bottom),
                  itemCount: entries.length,
                  itemBuilder: (context, i) => switch (entries[i]) {
                    final Spot s =>
                      _Entry(spot: s, store: store, onTap: () => onOpen(ordered, s)),
                    final ({String title, bool now}) g => GroupHeading(g.title, now: g.now),
                    _ => const SizedBox.shrink(),
                  },
                ),
              ),
            ),
    );
  }
}

class GroupHeading extends StatelessWidget {
  const GroupHeading(this.title, {super.key, this.now = false});

  final String title;
  final bool now;

  @override
  Widget build(BuildContext context) => Semantics(
        header: true,
        child: Container(
          decoration:
              BoxDecoration(border: Border(top: BorderSide(color: context.look.ink, width: 2))),
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 14),
          child: Row(children: [
            if (now) const SunMark(),
            Expanded(
                child: Text(now ? '$title, agora' : title, style: context.heading(26))),
          ]),
        ),
      );
}

class _Entry extends StatelessWidget {
  const _Entry({required this.spot, required this.store, required this.onTap});

  final Spot spot;
  final Store store;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final d = store.distanceTo(spot.position);
    final saved = store.saved.contains(spot.id);
    final ratio = spot.photo.ratio;
    final portrait = ratio < 1.15;
    final facts = [
      spot.area,
      if (spot.heading case final h?) 'olha para ${compassName(h)}',
      if (d != null) 'a ${formatDistance(d)}',
    ];
    final name = Text.rich(
        TextSpan(children: [
          if (saved)
            const WidgetSpan(
                alignment: PlaceholderAlignment.middle, child: SunMark(outlined: true)),
          TextSpan(text: spot.name),
        ]),
        maxLines: 4,
        style: context.heading(22));
    final photo = Hero(
        tag: 'foto-${spot.id}',
        child: AspectRatio(
            aspectRatio: ratio,
            child: Image.asset(spot.photo.file, fit: BoxFit.fill, cacheWidth: 824)));
    return Semantics(
      button: true,
      label: '${spot.name}, ${spot.area}${saved ? ', guardado' : ''}',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 28),
          child: LayoutBuilder(builder: (context, box) {
            if (portrait && context.textScale <= 1.15) {
              return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(width: box.maxWidth * 0.42, child: photo),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    name,
                    const SizedBox(height: 6),
                    for (final f in facts) Text(f, style: context.second),
                    const SizedBox(height: 10),
                    Text(spot.description,
                        maxLines: 7, overflow: TextOverflow.ellipsis, style: context.second),
                  ]),
                ),
                const SizedBox(width: 16),
              ]);
            }
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: portrait ? box.maxWidth * 0.6 : box.maxWidth, child: photo),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  name,
                  const SizedBox(height: 2),
                  Text(facts.join(' · '), style: context.second),
                  const SizedBox(height: 6),
                  Text(spot.description, style: context.second),
                ]),
              ),
            ]);
          }),
        ),
      ),
    );
  }
}
