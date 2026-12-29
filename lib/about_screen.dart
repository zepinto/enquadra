import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'models.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key, required this.city});

  final City city;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Sobre o Enquadra')),
        body: ListView(children: [
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text(
                'Cada ponto do mapa é o sítio de onde uma foto foi tirada, segundo as coordenadas '
                'que o autor publicou. O cone mostra para onde a câmara apontava, quando isso '
                'ficou registado.\n\n'
                'As fotos são da Wikimedia Commons e foram reduzidas. Cada uma mantém a licença '
                'do seu autor. O mapa é do OpenStreetMap e precisa de internet; as fotos e os '
                'textos funcionam sem rede.\n\n'
                'A tua localização só é usada no telefone, para mostrar distâncias.'),
          ),
          ListTile(
              title: const Text('Código e versões novas'),
              subtitle: const Text('zepinto.github.io/enquadra'),
              onTap: () => launchUrl(Uri.parse('https://zepinto.github.io/enquadra/'))),
          ListTile(
              title: const Text('Licenças do software'),
              onTap: () => showLicensePage(context: context, applicationName: 'Enquadra')),
          const Divider(),
          for (final s in city.spots)
            ListTile(
              dense: true,
              title: Text(s.name),
              subtitle: Text('${s.photo.author}, ${s.photo.license}'),
              onTap: () => launchUrl(Uri.parse(s.photo.source)),
            ),
        ]),
      );
}
