import 'package:material_ui/material_ui.dart';

/// Tokens do design system "Helpix" no Stitch; ver docs/design/README.md.
abstract final class HColors {
  static const background = Color(0xFFF4F3EF);
  static const surface = Color(0xFFFFFFFF);
  static const subtle = Color(0xFFEAE8E2);
  static const onSubtle = Color(0xFF474746);
  static const muted = Color(0xFF5F5E5E);
  static const faint = Color(0xFF787776);
  static const ink = Color(0xFF161616);
  static const onInkMuted = Color(0xFFADABAA);
  static const primary = Color(0xFF1FA971);
  static const onPrimary = Color(0xFF002112);
  static const primaryText = Color(0xFF006C45);
  static const primaryContainer = Color(0xFFE6F6EE);
  static const onPrimaryContainer = Color(0xFF005233);
  static const remainingText = Color(0xFFB12A2E);
  static const remainingContainer = Color(0xFFFFEDEB);
  static const onRemainingContainer = Color(0xFF8F0D19);
  static const outline = Color(0xFFC8C6C5);
  static const outlineVariant = Color(0xFFE5E2E1);
  static const track = Color(0xFFECEAE4);
}

abstract final class HText {
  static const _tabular = [FontFeature.tabularFigures()];

  static TextStyle _nunito(double size, double height, int weight) => TextStyle(
    fontFamily: 'NunitoSans',
    fontSize: size,
    height: height / size,
    fontWeight: FontWeight.values[weight ~/ 100 - 1],
    fontVariations: [FontVariation.weight(weight.toDouble())],
    fontFeatures: _tabular,
    color: HColors.ink,
  );

  static TextStyle display(double size) => TextStyle(
    fontFamily: 'InstrumentSerif',
    fontSize: size,
    height: 1.12,
    letterSpacing: -size / 100,
    fontFeatures: _tabular,
    color: HColors.ink,
  );

  static final headline = _nunito(20, 26, 700);
  static final title = _nunito(16, 22, 700);
  static final titleSm = _nunito(14, 20, 700);
  static final body = _nunito(14, 20, 500);
  static final bodySm = _nunito(12, 16, 500);
  static final label = _nunito(13, 18, 700);
  static final labelSm = _nunito(12, 16, 600);
}

const cardShadow = [BoxShadow(color: Color(0x0A161616), offset: Offset(0, 4), blurRadius: 20)];

ThemeData helpixTheme() {
  OutlineInputBorder border(Color c) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: c));
  return ThemeData(
    fontFamily: 'NunitoSans',
    scaffoldBackgroundColor: HColors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: HColors.primary,
      primary: HColors.primary,
      onPrimary: HColors.onPrimary,
      surface: HColors.surface,
      onSurface: HColors.ink,
      error: HColors.remainingText,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: HColors.background,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      labelStyle: HText.body.copyWith(color: HColors.muted),
      hintStyle: HText.body.copyWith(color: HColors.faint),
      border: border(HColors.outlineVariant),
      enabledBorder: border(HColors.outlineVariant),
      focusedBorder: border(HColors.ink),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: HText.label,
        shape: const StadiumBorder(),
      ),
    ),
  );
}
