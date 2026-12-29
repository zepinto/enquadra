# Enquadra

Mapa de sítios para fotografar, cidade a cidade. Começa pelo Porto, com 51 sítios.

- **Descarregar:** https://zepinto.github.io/enquadra/
- **Versão web** (também para iPhone): https://zepinto.github.io/enquadra/app/

Cada ponto é o sítio **de onde** a foto foi tirada, segundo as coordenadas publicadas pelo autor, e não o
sítio do monumento. A linha mostra para onde a câmara apontava, quando isso ficou registado; no sítio escolhido, outra linha, amarela, aponta para o sol. A ficha de cada
sítio diz a melhor luz, onde está o sol agora em relação à câmara e as horas do nascer e do pôr do sol.

A direção da câmara é a que o autor publicou. Em dez sítios sem esse dado foi deduzida, comparando os monumentos
visíveis na foto com as posições deles no OpenStreetMap (`headingDeduced` no ficheiro da cidade). A longitude da
foto `rabelos-gaia` foi corrigida de -8.6226 para -8.6126: a publicada não corresponde ao que se vê na foto.

Feito em Flutter, para Android, iPhone e web. As fotos e os textos funcionam sem rede; o mapa precisa de internet.

## Compilar

```
flutter pub get
flutter test
flutter build apk --release --target-platform android-arm,android-arm64
```

O APK é assinado com a chave de debug da máquina que o compila. Para que as atualizações se instalem por cima,
compila sempre na mesma máquina.

O workflow `ios.yml` compila a app de iPhone sem assinatura em cada tag `v*` e junta-a à release. Para a instalar
num iPhone é preciso assiná-la com uma conta Apple. O `pages.yml` publica a página e a versão web em cada push
para `main`.

## Juntar uma cidade

1. Cria `assets/cities/<cidade>.json` com o formato de `porto.json` e põe as fotos em `assets/photos/<cidade>/`.
2. Junta o ficheiro a `cityFiles`, em `lib/models.dart`, e a pasta das fotos ao `pubspec.yaml`.
3. Corre `flutter test`, que confirma fotos, categorias, licenças e coordenadas.

A app abre a primeira cidade da lista. O seletor de cidades ainda está por fazer.

## Fotos e mapa

As fotos vêm da Wikimedia Commons, reduzidas, cada uma com a licença do seu autor: ver [CREDITOS.md](CREDITOS.md).
O mapa é © dos contribuidores do [OpenStreetMap](https://www.openstreetmap.org/copyright).
