import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'models.dart';
import 'sight.dart';
import 'store.dart';
import 'sun.dart';
import 'theme.dart';

/// One place. Swiping sideways goes through the places it was opened from.
class SpotScreen extends StatefulWidget {
  const SpotScreen(
      {super.key,
      required this.spots,
      required this.first,
      required this.store,
      required this.onShow});

  final List<Spot> spots;
  final Spot first;
  final Store store;
  final void Function(Spot) onShow;

  @override
  State<SpotScreen> createState() => _SpotScreenState();
}

class _SpotScreenState extends State<SpotScreen> {
  late Spot _spot = widget.first;
  late final _pages = PageController(initialPage: widget.spots.indexOf(widget.first));

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _walk() async {
    final to = '${_spot.position.latitude},${_spot.position.longitude}';
    final url = defaultTargetPlatform == TargetPlatform.iOS
        ? 'https://maps.apple.com/?daddr=$to&dirflg=w'
        : 'https://www.google.com/maps/dir/?api=1&destination=$to&travelmode=walking';
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Não foi possível abrir os mapas.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final look = context.look;
    return Scaffold(
      body: Column(children: [
        Expanded(
          child: Stack(children: [
            PageView.builder(
              controller: _pages,
              itemCount: widget.spots.length,
              onPageChanged: (i) {
                setState(() => _spot = widget.spots[i]);
                widget.onShow(_spot);
              },
              itemBuilder: (_, i) => _SpotPage(spot: widget.spots[i], store: widget.store),
            ),
            Positioned(
                left: 8,
                top: MediaQuery.viewPaddingOf(context).top + 8,
                child: const BackArrow(overPhoto: true)),
          ]),
        ),
        Container(
          decoration: BoxDecoration(
              color: look.surface, border: Border(top: BorderSide(color: look.ink, width: 2))),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(children: [
                Expanded(
                    child: _Button('Ir a pé até aqui',
                        fill: look.ink, text: look.onInk, onTap: _walk)),
                const SizedBox(width: 8),
                ListenableBuilder(
                  listenable: widget.store,
                  builder: (_, _) {
                    final saved = widget.store.saved.contains(_spot.id);
                    return Semantics(
                      toggled: saved,
                      child: _Button(saved ? 'Guardado' : 'Guardar',
                          fill: saved ? look.sun : look.surface,
                          text: saved ? iron : look.ink,
                          onTap: () => widget.store.toggleSaved(_spot.id)),
                    );
                  },
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

class _Button extends StatelessWidget {
  const _Button(this.label, {required this.fill, required this.text, required this.onTap});

  final String label;
  final Color fill, text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: Material(
          color: fill,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(2),
              side: BorderSide(color: context.look.ink, width: 1.5)),
          child: InkWell(
            onTap: onTap,
            child: Container(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 112),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: Text(label,
                        maxLines: 1, style: context.strong.copyWith(color: text)))),
          ),
        ),
      );
}

class _SpotPage extends StatelessWidget {
  const _SpotPage({required this.spot, required this.store});

  final Spot spot;
  final Store store;

  @override
  Widget build(BuildContext context) {
    final look = context.look;
    final screen = MediaQuery.sizeOf(context);
    final photo = spot.photo;
    final d = store.distanceTo(spot.position);
    final photoHeight =
        (screen.width / photo.ratio).clamp(0.0, screen.height * (screen.height < 700 ? 0.5 : 0.62));
    final facts = _Facts(spot: spot);
    final now = DateTime.now();
    final times = sunTimes(now, spot.position);
    String clock(DateTime? t) => t == null ? '—' : TimeOfDay.fromDateTime(t).format(context);
    final diagram = Semantics(
        label: 'O sol nasce às ${clock(times.rise)} e põe-se às ${clock(times.set)}.',
        child: CustomPaint(
            size: const Size(280, 224),
            painter: SunDiagram(
                look: look, heading: spot.heading, at: spot.position, now: now)));
    return ListView(padding: EdgeInsets.zero, children: [
      Semantics(
        button: true,
        label: '${spot.name}. Ampliar a foto',
        excludeSemantics: true,
        child: GestureDetector(
          onTap: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => _FullPhoto(spot: spot))),
          child: Container(
              color: look.backdrop,
              height: photoHeight,
              alignment: Alignment.center,
              child: Hero(
                  tag: 'foto-${spot.id}',
                  child: AspectRatio(
                      aspectRatio: photo.ratio,
                      child: Image.asset(photo.file, fit: BoxFit.fill)))),
        ),
      ),
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 6, children: [
                Text('Foto de', style: context.small),
                _Link(photo.author,
                    label: 'Original de ${photo.author} na Wikimedia Commons',
                    url: photo.source),
                if (photo.date.isNotEmpty)
                  Text(photo.date.split('-').first, style: context.small),
                _Link(photo.license, label: 'Licença ${photo.license}', url: photo.licenseUrl),
              ]),
              const SizedBox(height: 6),
              Semantics(header: true, child: Text(spot.name, style: context.heading(30))),
              const SizedBox(height: 8),
              Text(d == null ? spot.area : '${spot.area} · a ${formatDistance(d)}',
                  style: context.second),
              const SizedBox(height: 18),
              Text(spot.description, style: context.body),
              const SizedBox(height: 12),
              Text(spot.tip, style: context.body.copyWith(fontWeight: FontWeight.w500)),
              const SizedBox(height: 24),
              Center(child: diagram),
              const SizedBox(height: 16),
              facts,
            ]),
          ),
        ),
      ),
    ]);
  }
}

class _Facts extends StatelessWidget {
  const _Facts({required this.spot});

  final Spot spot;

  @override
  Widget build(BuildContext context) {
    final light = lightNow(DateTime.now(), spot.position, spot.heading);
    final h = spot.heading;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final (start, rest) in [
        if (h != null)
          (
            'Olha para ${compassName(h)}',
            spot.headingDeduced
                ? ' (cerca de ${(h / 5).round() * 5 % 360}°, deduzido da foto).'
                : ' (${h.round()}°).'
          )
        else
          ('A direção', ' não ficou registada.'),
        ('Melhor luz:', ' ${spot.light.toLowerCase()}.'),
        if (light == 'É noite') ('Agora', ' é noite.') else ('Agora:', ' ${light.toLowerCase()}.'),
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text.rich(TextSpan(text: start, children: [
            TextSpan(text: rest, style: const TextStyle(fontWeight: FontWeight.w400)),
          ]), style: context.strong.copyWith(fontSize: 17)),
        ),
    ]);
  }
}

class _Link extends StatelessWidget {
  const _Link(this.text, {required this.label, required this.url});

  final String text, label, url;

  @override
  Widget build(BuildContext context) => Semantics(
        link: true,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          onTap: () => launchUrl(Uri.parse(url)),
          child: Container(
              constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
              child: Align(
                  widthFactor: 1,
                  heightFactor: 1,
                  alignment: Alignment.centerLeft,
                  child: Text(text,
                      style: context.small.copyWith(
                          color: context.look.link,
                          decoration: TextDecoration.underline,
                          decorationColor: context.look.link)))),
        ),
      );
}

class _FullPhoto extends StatelessWidget {
  const _FullPhoto({required this.spot});

  final Spot spot;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.look.backdrop,
        body: Stack(children: [
          SizedBox.expand(
              child: InteractiveViewer(
                  maxScale: 5,
                  child: Image.asset(spot.photo.file, semanticLabel: spot.name))),
          Positioned(
              left: 8,
              top: MediaQuery.viewPaddingOf(context).top + 8,
              child: const BackArrow(overPhoto: true)),
        ]),
      );
}
