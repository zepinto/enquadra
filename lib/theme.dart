import 'package:flutter/material.dart';

/// Colours taken from the city: granite, bridge iron, azulejo and tram yellow.
/// Yellow is only for the sun and for state, never for text.
class Palette extends ThemeExtension<Palette> {
  const Palette(
      {required this.ground,
      required this.surface,
      required this.band,
      required this.onBand,
      required this.ink,
      required this.onInk,
      required this.soft,
      required this.rule,
      required this.link,
      required this.sun,
      required this.backdrop,
      required this.map});

  final Color ground, surface, band, onBand, ink, onInk, soft, rule, link, sun, backdrop;
  final ColorFilter map;

  static const light = Palette(
      ground: Color(0xFFECEEEC),
      surface: Color(0xFFFAFBFA),
      band: iron,
      onBand: Color(0xFFF4F5F3),
      ink: iron,
      onInk: Color(0xFFFAFBFA),
      soft: Color(0xFF4A5966),
      rule: Color(0xFFB9C0C4),
      link: Color(0xFF1B3F94),
      sun: Color(0xFFF2B705),
      backdrop: iron,
      map: ColorFilter.matrix([
        0.449, 0.501, 0.051, 0, 6, //
        0.149, 0.801, 0.051, 0, 6, //
        0.149, 0.501, 0.351, 0, 6, //
        0, 0, 0, 1, 0, //
      ]));

  static const dark = Palette(
      ground: Color(0xFF16212B),
      surface: Color(0xFF1F2C38),
      band: Color(0xFF1F2C38),
      onBand: Color(0xFFE9EDEF),
      ink: Color(0xFFE9EDEF),
      onInk: Color(0xFF16212B),
      soft: Color(0xFFA9B5BF),
      rule: Color(0xFF3A4955),
      link: Color(0xFF9DB8F2),
      sun: Color(0xFFF5C21B),
      backdrop: Color(0xFF0F1820),
      map: ColorFilter.matrix([
        -0.10, -0.33, -0.04, 0, 146, //
        -0.10, -0.33, -0.04, 0, 152, //
        -0.10, -0.33, -0.04, 0, 162, //
        0, 0, 0, 1, 0, //
      ]));

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(Palette? other, double t) => t < 0.5 ? this : other ?? this;
}

const iron = Color(0xFF15222E);

extension Look on BuildContext {
  Palette get look => Theme.of(this).extension<Palette>()!;

  /// Styles by use. Names and headings are condensed because spot names are long.
  TextStyle heading(double size) => TextStyle(
      fontFamily: 'Barlow Semi Condensed',
      fontWeight: FontWeight.w600,
      fontSize: size,
      height: 1.1,
      color: look.ink);
  TextStyle get body => TextStyle(fontSize: 17, height: 25 / 17, color: look.ink);
  TextStyle get strong =>
      TextStyle(fontSize: 16, height: 22 / 16, fontWeight: FontWeight.w500, color: look.ink);
  TextStyle get second => TextStyle(fontSize: 15, height: 20 / 15, color: look.soft);
  TextStyle get small => TextStyle(fontSize: 14, height: 20 / 14, color: look.soft);

  double get textScale => MediaQuery.textScalerOf(this).scale(10) / 10;
}

ThemeData themeFrom(Palette p, Brightness brightness) => ThemeData(
      brightness: brightness,
      fontFamily: 'Barlow',
      scaffoldBackgroundColor: p.ground,
      colorScheme: ColorScheme.fromSeed(
          seedColor: p.link,
          brightness: brightness,
          primary: p.ink,
          onPrimary: p.onInk,
          surface: p.surface,
          onSurface: p.ink),
      splashFactory: NoSplash.splashFactory,
      highlightColor: p.ink.withValues(alpha: 0.08),
      snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          elevation: 0,
          shape: const RoundedRectangleBorder(),
          backgroundColor: p.ink,
          contentTextStyle: TextStyle(
              fontFamily: 'Barlow', fontSize: 16, height: 22 / 16, color: p.onInk)),
      extensions: [p],
    );

/// The small yellow square that marks "this one" and "saved".
class SunMark extends StatelessWidget {
  const SunMark({super.key, this.outlined = false});

  final bool outlined;

  @override
  Widget build(BuildContext context) => Container(
      width: 10,
      height: 10,
      margin: const EdgeInsets.only(right: 8),
      decoration: BoxDecoration(
          color: context.look.sun,
          border: outlined ? Border.all(color: context.look.ink, width: 1.5) : null));
}

class BackArrow extends StatelessWidget {
  const BackArrow({super.key, this.overPhoto = false});

  final bool overPhoto;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'Voltar',
        child: InkWell(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
              width: 44,
              height: 44,
              color: overPhoto ? iron.withValues(alpha: 0.7) : null,
              child: Icon(Icons.arrow_back,
                  size: 24, color: overPhoto ? Colors.white : context.look.onBand)),
        ),
      );
}

/// The dark band at the top of the home and about screens.
class Band extends StatelessWidget {
  const Band({super.key, required this.children, this.padding = 16});

  final List<Widget> children;
  final double padding;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: context.look.band,
        child: SafeArea(
          bottom: false,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
                padding: EdgeInsets.only(left: padding), child: Row(children: children)),
          ),
        ),
      );
}

Duration motion(BuildContext context, int ms) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : Duration(milliseconds: ms);
