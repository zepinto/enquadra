import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'models.dart';
import 'store.dart';
import 'sun.dart';

class DetailScreen extends StatelessWidget {
  const DetailScreen({super.key, required this.spot, required this.store});

  final Spot spot;
  final Store store;

  Future<void> _directions(BuildContext context) async {
    final to = '${spot.position.latitude},${spot.position.longitude}';
    final url = defaultTargetPlatform == TargetPlatform.iOS
        ? 'https://maps.apple.com/?daddr=$to&dirflg=w'
        : 'https://www.google.com/maps/dir/?api=1&destination=$to&travelmode=walking';
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Não foi possível abrir os mapas.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final now = DateTime.now();
    final times = sunTimes(now, spot.position);
    String clock(DateTime? t) => t == null ? '—' : TimeOfDay.fromDateTime(t).format(context);
    final d = store.distanceTo(spot.position);
    final heading = spot.heading;
    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverAppBar(
          pinned: true,
          expandedHeight: MediaQuery.sizeOf(context).height * 0.5,
          foregroundColor: Colors.white,
          backgroundColor: Colors.black,
          actions: [
            ListenableBuilder(
              listenable: store,
              builder: (_, _) {
                final saved = store.saved.contains(spot.id);
                return IconButton.filled(
                  style: IconButton.styleFrom(
                      backgroundColor: Colors.black45, foregroundColor: Colors.white),
                  tooltip: saved ? 'Retirar das guardadas' : 'Guardar',
                  icon: Icon(saved ? Icons.bookmark : Icons.bookmark_outline),
                  onPressed: () => store.toggleSaved(spot.id),
                );
              },
            ),
            const SizedBox(width: 8),
          ],
          flexibleSpace: FlexibleSpaceBar(
            background: Semantics(
              button: true,
              label: 'Ver a foto inteira',
              child: GestureDetector(
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => _FullPhoto(spot: spot))),
                child: Stack(fit: StackFit.expand, children: [
                  Image.asset(spot.photo.file, fit: BoxFit.cover),
                  const DecoratedBox(
                      decoration: BoxDecoration(
                          gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment(0, -0.5),
                              colors: [Color(0x99000000), Colors.transparent]))),
                ]),
              ),
            ),
          ),
        ),
        SliverSafeArea(
          top: false,
          sliver: SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            sliver: SliverList.list(children: [
              Text(spot.name,
                  style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(d == null ? spot.area : '${spot.area}, a ${formatDistance(d)} de ti',
                  style: text.bodyMedium),
              const SizedBox(height: 16),
              Text(spot.description, style: text.bodyLarge),
              const SizedBox(height: 12),
              Text(spot.tip, style: text.bodyLarge),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => _directions(context),
                icon: const Icon(Icons.directions_walk),
                label: const Text('Ir a pé até aqui'),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
              ),
              const SizedBox(height: 12),
              _Fact(Icons.wb_sunny_outlined, 'Melhor luz', spot.light),
              _Fact(Icons.schedule, 'Agora', lightNow(now, spot.position, heading)),
              _Fact(Icons.wb_twilight, 'Sol hoje',
                  'Nasce às ${clock(times.rise)}, põe-se às ${clock(times.set)}'),
              if (heading != null)
                _Fact(Icons.explore_outlined, 'Aponta para',
                    '${compassName(heading)} (${heading.round()}°)'),
              const Divider(height: 32),
              Text('Foto de ${spot.photo.author}, ${spot.photo.date.split('-').first}. '
                  'Reduzida a partir do original.', style: text.bodySmall),
              Wrap(spacing: 8, children: [
                TextButton(
                    onPressed: () => launchUrl(Uri.parse(spot.photo.source)),
                    child: const Text('Original na Wikimedia Commons')),
                TextButton(
                    onPressed: () => launchUrl(Uri.parse(spot.photo.licenseUrl)),
                    child: Text('Licença ${spot.photo.license}')),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.icon, this.label, this.value);

  final IconData icon;
  final String label, value;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(label, style: Theme.of(context).textTheme.bodySmall),
        subtitle: Text(value, style: Theme.of(context).textTheme.bodyLarge),
      );
}

class _FullPhoto extends StatelessWidget {
  const _FullPhoto({required this.spot});

  final Spot spot;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        extendBodyBehindAppBar: true,
        appBar: AppBar(backgroundColor: Colors.transparent, foregroundColor: Colors.white),
        body: SizedBox.expand(
            child: InteractiveViewer(
                maxScale: 5,
                child: Image.asset(spot.photo.file, semanticLabel: spot.name))),
      );
}
