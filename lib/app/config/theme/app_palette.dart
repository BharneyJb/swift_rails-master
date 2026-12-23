import 'package:flutter/material.dart';

/// The app's colours, one set for light and one for dark. Read them with
/// `context.palette`. The purple and orange come from the Swift Rails artwork.
class AppPalette extends ThemeExtension<AppPalette> {
  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color ink;
  final Color muted;
  final Color line;

  /// Brand colour for buttons, links and icons, with [onBrand] on top of it.
  final Color brand;
  final Color onBrand;
  final Color brandSoft;

  /// Large brand areas. Always dark enough for white text.
  final Color hero;

  final Color accent;
  final Color accentInk;
  final Color accentSoft;
  final Color success;
  final Color successSoft;
  final Color danger;
  final Color dangerSoft;

  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.ink,
    required this.muted,
    required this.line,
    required this.brand,
    required this.onBrand,
    required this.brandSoft,
    required this.hero,
    required this.accent,
    required this.accentInk,
    required this.accentSoft,
    required this.success,
    required this.successSoft,
    required this.danger,
    required this.dangerSoft,
  });

  static const light = AppPalette(
    background: Color(0xFFF6F4FA),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFEFEBF7),
    ink: Color(0xFF1A1230),
    muted: Color(0xFF655D78),
    line: Color(0xFFE3DDEE),
    brand: Color(0xFF4001A8),
    onBrand: Color(0xFFFFFFFF),
    brandSoft: Color(0xFFEBE3FA),
    hero: Color(0xFF4001A8),
    accent: Color(0xFFF0922B),
    accentInk: Color(0xFF8A4B00),
    accentSoft: Color(0xFFFDEFDD),
    success: Color(0xFF1B7A43),
    successSoft: Color(0xFFE0F3E7),
    danger: Color(0xFFC0273B),
    dangerSoft: Color(0xFFFBE4E7),
  );

  static const dark = AppPalette(
    background: Color(0xFF120C1E),
    surface: Color(0xFF1D1530),
    surfaceAlt: Color(0xFF2A2042),
    ink: Color(0xFFF3EFFB),
    muted: Color(0xFFAFA6C4),
    line: Color(0xFF3A2F55),
    brand: Color(0xFFBBA0FF),
    onBrand: Color(0xFF22064F),
    brandSoft: Color(0xFF33235C),
    hero: Color(0xFF2F0B78),
    accent: Color(0xFFF5A54A),
    accentInk: Color(0xFFFFC98A),
    accentSoft: Color(0xFF43301A),
    success: Color(0xFF6FD69A),
    successSoft: Color(0xFF17392A),
    danger: Color(0xFFFF8FA0),
    dangerSoft: Color(0xFF4A1E2A),
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      background: mix(background, other.background),
      surface: mix(surface, other.surface),
      surfaceAlt: mix(surfaceAlt, other.surfaceAlt),
      ink: mix(ink, other.ink),
      muted: mix(muted, other.muted),
      line: mix(line, other.line),
      brand: mix(brand, other.brand),
      onBrand: mix(onBrand, other.onBrand),
      brandSoft: mix(brandSoft, other.brandSoft),
      hero: mix(hero, other.hero),
      accent: mix(accent, other.accent),
      accentInk: mix(accentInk, other.accentInk),
      accentSoft: mix(accentSoft, other.accentSoft),
      success: mix(success, other.success),
      successSoft: mix(successSoft, other.successSoft),
      danger: mix(danger, other.danger),
      dangerSoft: mix(dangerSoft, other.dangerSoft),
    );
  }
}

extension AppThemeContext on BuildContext {
  /// Falls back to the light colours where no [AppTheme] is installed.
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
  TextTheme get text => Theme.of(this).textTheme;
}
