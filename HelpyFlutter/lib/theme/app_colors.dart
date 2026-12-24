import 'package:flutter/material.dart';

// Constantes de la paleta clara para código sin BuildContext.
// Dentro de un widget usa siempre HelpyTokens.of(context).
const Color bg = Color(0xFFF2F2F7);
const Color surface = Color(0xFFFFFFFF);
const Color ink = Color(0xFF111114);
const Color inkSoft = Color(0xFF5A5A60);
const Color inkFaint = Color(0xFF6C6C72);
const Color line = Color(0xFFE3E3E8);
const Color fill = Color(0xFFEEEEF2);
const Color accent = Color(0xFF111114);
const Color forestDeep = Color(0xFF000000);
const Color lime = Color(0xFF111114);
const Color limeBorder = Color(0xFF3A3A3C);

const Color success = Color(0xFF1E7E34);
const Color info = Color(0xFF3A3A3C);
const Color warning = Color(0xFFB25000);
const Color warningFill = Color(0xFFFFF3DF);
const Color danger = Color(0xFFD70015);

const Color cProtein = Color(0xFFF0305A);
const Color cCarbs = Color(0xFFF28A0C);
const Color cFat = Color(0xFF2F7CF6);
const Color cWater = Color(0xFF1C9FE0);
const Color cSteps = Color(0xFF28A84A);

/// Tokens de color de Helpy sobre la base de iOS: fondo agrupado, superficies
/// opacas sin borde y grafito como único acento. El color queda para los datos.
@immutable
class HelpyTokens extends ThemeExtension<HelpyTokens> {
  const HelpyTokens({
    required this.canvas,
    required this.surface,
    required this.surfaceElevated,
    required this.bezelOuter,
    required this.tint,
    required this.border,
    required this.borderHighlight,
    required this.ink,
    required this.inkSoft,
    required this.inkFaint,
    required this.accent,
    required this.onAccent,
    required this.heroBg,
    required this.heroBgDeep,
    required this.heroBorder,
    required this.heroInk,
    required this.lime,
    required this.limeBorder,
    required this.success,
    required this.info,
    required this.warning,
    required this.warningFill,
    required this.danger,
    required this.dangerFill,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.water,
    required this.steps,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceElevated;
  final Color bezelOuter;
  final Color tint;
  final Color border;
  final Color borderHighlight;
  final Color ink;
  final Color inkSoft;
  final Color inkFaint;
  final Color accent;
  final Color onAccent;
  final Color heroBg;
  final Color heroBgDeep;
  final Color heroBorder;
  final Color heroInk;
  final Color lime;
  final Color limeBorder;
  final Color success;
  final Color info;
  final Color warning;
  final Color warningFill;
  final Color danger;
  final Color dangerFill;
  final Color protein;
  final Color carbs;
  final Color fat;
  final Color water;
  final Color steps;

  static const HelpyTokens light = HelpyTokens(
    canvas: Color(0xFFF2F2F7),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFFFFFFF),
    bezelOuter: Color(0xFFFFFFFF),
    tint: Color(0xFFEEEEF2),
    border: Color(0xFFE3E3E8),
    borderHighlight: Color(0xFFFFFFFF),
    ink: Color(0xFF111114),
    inkSoft: Color(0xFF5A5A60),
    inkFaint: Color(0xFF6C6C72),
    accent: Color(0xFF111114),
    onAccent: Color(0xFFFFFFFF),
    heroBg: Color(0xFFFFFFFF),
    heroBgDeep: Color(0xFFF2F2F7),
    heroBorder: Color(0xFFE3E3E8),
    heroInk: Color(0xFF111114),
    lime: Color(0xFF111114),
    limeBorder: Color(0xFF3A3A3C),
    success: Color(0xFF1E7E34),
    info: Color(0xFF3A3A3C),
    warning: Color(0xFFB25000),
    warningFill: Color(0xFFFFF3DF),
    danger: Color(0xFFD70015),
    dangerFill: Color(0xFFFFE8EA),
    protein: Color(0xFFF0305A),
    carbs: Color(0xFFF28A0C),
    fat: Color(0xFF2F7CF6),
    water: Color(0xFF1C9FE0),
    steps: Color(0xFF28A84A),
  );

  static const HelpyTokens dark = HelpyTokens(
    canvas: Color(0xFF000000),
    surface: Color(0xFF1C1C1E),
    surfaceElevated: Color(0xFF1C1C1E),
    bezelOuter: Color(0xFF1C1C1E),
    tint: Color(0xFF2C2C2E),
    border: Color(0xFF38383A),
    borderHighlight: Color(0x14FFFFFF),
    ink: Color(0xFFFFFFFF),
    inkSoft: Color(0xFFAEAEB2),
    inkFaint: Color(0xFF98989F),
    accent: Color(0xFFFFFFFF),
    onAccent: Color(0xFF111114),
    heroBg: Color(0xFF1C1C1E),
    heroBgDeep: Color(0xFF000000),
    heroBorder: Color(0xFF38383A),
    heroInk: Color(0xFFFFFFFF),
    lime: Color(0xFFFFFFFF),
    limeBorder: Color(0xFFD1D1D6),
    success: Color(0xFF30D158),
    info: Color(0xFFD1D1D6),
    warning: Color(0xFFFF9F0A),
    warningFill: Color(0xFF33240A),
    danger: Color(0xFFFF453A),
    dangerFill: Color(0xFF3A1719),
    protein: Color(0xFFFF4F70),
    carbs: Color(0xFFFF9F0A),
    fat: Color(0xFF4C9BFF),
    water: Color(0xFF4CC2FF),
    steps: Color(0xFF30D158),
  );

  static HelpyTokens of(BuildContext context) =>
      Theme.of(context).extension<HelpyTokens>() ??
      (Theme.of(context).brightness == Brightness.dark ? dark : light);

  @override
  HelpyTokens copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceElevated,
    Color? bezelOuter,
    Color? tint,
    Color? border,
    Color? borderHighlight,
    Color? ink,
    Color? inkSoft,
    Color? inkFaint,
    Color? accent,
    Color? onAccent,
    Color? heroBg,
    Color? heroBgDeep,
    Color? heroBorder,
    Color? heroInk,
    Color? lime,
    Color? limeBorder,
    Color? success,
    Color? info,
    Color? warning,
    Color? warningFill,
    Color? danger,
    Color? dangerFill,
    Color? protein,
    Color? carbs,
    Color? fat,
    Color? water,
    Color? steps,
  }) => HelpyTokens(
    canvas: canvas ?? this.canvas,
    surface: surface ?? this.surface,
    surfaceElevated: surfaceElevated ?? this.surfaceElevated,
    bezelOuter: bezelOuter ?? this.bezelOuter,
    tint: tint ?? this.tint,
    border: border ?? this.border,
    borderHighlight: borderHighlight ?? this.borderHighlight,
    ink: ink ?? this.ink,
    inkSoft: inkSoft ?? this.inkSoft,
    inkFaint: inkFaint ?? this.inkFaint,
    accent: accent ?? this.accent,
    onAccent: onAccent ?? this.onAccent,
    heroBg: heroBg ?? this.heroBg,
    heroBgDeep: heroBgDeep ?? this.heroBgDeep,
    heroBorder: heroBorder ?? this.heroBorder,
    heroInk: heroInk ?? this.heroInk,
    lime: lime ?? this.lime,
    limeBorder: limeBorder ?? this.limeBorder,
    success: success ?? this.success,
    info: info ?? this.info,
    warning: warning ?? this.warning,
    warningFill: warningFill ?? this.warningFill,
    danger: danger ?? this.danger,
    dangerFill: dangerFill ?? this.dangerFill,
    protein: protein ?? this.protein,
    carbs: carbs ?? this.carbs,
    fat: fat ?? this.fat,
    water: water ?? this.water,
    steps: steps ?? this.steps,
  );

  @override
  HelpyTokens lerp(covariant ThemeExtension<HelpyTokens>? other, double t) {
    if (other is! HelpyTokens) return this;
    return HelpyTokens(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      bezelOuter: Color.lerp(bezelOuter, other.bezelOuter, t)!,
      tint: Color.lerp(tint, other.tint, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderHighlight: Color.lerp(borderHighlight, other.borderHighlight, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkSoft: Color.lerp(inkSoft, other.inkSoft, t)!,
      inkFaint: Color.lerp(inkFaint, other.inkFaint, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      heroBg: Color.lerp(heroBg, other.heroBg, t)!,
      heroBgDeep: Color.lerp(heroBgDeep, other.heroBgDeep, t)!,
      heroBorder: Color.lerp(heroBorder, other.heroBorder, t)!,
      heroInk: Color.lerp(heroInk, other.heroInk, t)!,
      lime: Color.lerp(lime, other.lime, t)!,
      limeBorder: Color.lerp(limeBorder, other.limeBorder, t)!,
      success: Color.lerp(success, other.success, t)!,
      info: Color.lerp(info, other.info, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningFill: Color.lerp(warningFill, other.warningFill, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerFill: Color.lerp(dangerFill, other.dangerFill, t)!,
      protein: Color.lerp(protein, other.protein, t)!,
      carbs: Color.lerp(carbs, other.carbs, t)!,
      fat: Color.lerp(fat, other.fat, t)!,
      water: Color.lerp(water, other.water, t)!,
      steps: Color.lerp(steps, other.steps, t)!,
    );
  }
}

/// Espaciado en una rejilla de 4 pt.
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;

  /// Margen lateral de todas las pantallas.
  static const double page = 16;

  /// Separación entre secciones.
  static const double section = 28;
}

/// Radios. Las formas usan esquina continua (superelipse), como en iOS.
abstract final class AppRadius {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 22;
  static const double xl = 28;
  static const double pill = 999;

  /// Forma de esquina continua para tarjetas, botones y campos.
  static RoundedSuperellipseBorder shape(
    double radius, {
    BorderSide side = BorderSide.none,
  }) => RoundedSuperellipseBorder(
    borderRadius: BorderRadius.circular(radius),
    side: side,
  );
}
