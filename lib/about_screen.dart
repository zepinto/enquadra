import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'list_view.dart';
import 'models.dart';
import 'theme.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key, required this.city});

  final City city;

  static const _text = [
    'Cada ponto do mapa é o sítio de onde uma foto foi tirada, segundo as coordenadas que o '
        'autor publicou. A linha mostra para onde a câmara apontava, quando isso ficou registado. '
        'Um círculo aberto quer dizer que não ficou.',
    'No sítio escolhido, a linha amarela tracejada aponta para o sol a esta hora.',
    'As fotos são da Wikimedia Commons e foram reduzidas. Cada uma mantém a licença do seu '
        'autor. O mapa é do OpenStreetMap, com as cores alteradas, e precisa de internet. As '
        'fotos e os textos funcionam sem rede.',
    'A tua localização só é usada no telefone, para mostrar distâncias.',
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(children: [
          Band(padding: 4, children: [
            const BackArrow(),
            const SizedBox(width: 8),
            Expanded(
                child: Text('Sobre o Enquadra',
                    style: context.heading(22).copyWith(color: context.look.onBand))),
          ]),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ListView(
                  padding: EdgeInsets.only(
                      top: 20, bottom: 20 + MediaQuery.viewPaddingOf(context).bottom),
                  children: [
                    for (final t in _text)
                      Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                          child: Text(t, style: context.body)),
                    _row(context, 'Código e versões novas',
                        () => launchUrl(Uri.parse('https://zepinto.github.io/enquadra/'))),
                    _row(context, 'Licenças do software',
                        () => showLicensePage(context: context, applicationName: 'Enquadra')),
                    const SizedBox(height: 20),
                    const GroupHeading('Fotos'),
                    for (final s in city.spots)
                      Semantics(
                        link: true,
                        label: '${s.name}. Foto de ${s.photo.author}, ${s.photo.license}. '
                            'Abrir original',
                        excludeSemantics: true,
                        child: InkWell(
                          onTap: () => launchUrl(Uri.parse(s.photo.source)),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                            child:
                                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(s.name, style: context.strong),
                              Text('${s.photo.author}, ${s.photo.license}', style: context.second),
                            ]),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ]),
      );

  Widget _row(BuildContext context, String text, VoidCallback onTap) => Semantics(
        link: true,
        child: InkWell(
          onTap: onTap,
          child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              alignment: Alignment.centerLeft,
              child: Text(text,
                  style: context.strong.copyWith(
                      color: context.look.link,
                      decoration: TextDecoration.underline,
                      decorationColor: context.look.link))),
        ),
      );
}
