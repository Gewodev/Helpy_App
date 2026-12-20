import 'package:flutter/material.dart';

const Color bg = Color(0xFFF5F5F7); // Studio Alabaster
const Color surface = Color(0xFFFFFFFF); // Pure White
const Color ink = Color(0xFF18181B); // Deep Charcoal Ink
const Color inkSoft = Color(
  0xFF52525B,
); // High-Contrast Neutral Gray (WCAG AA+)
const Color inkFaint = Color(0xFF71717A); // Refined Metadata Gray (WCAG AA)
const Color line = Color(0xFFE4E4E7); // Hairline Neutral Border
const Color fill = Color(0xFFF0F0F3); // Soft Neutral Surface Fill
const Color accent = Color(0xFF18181B); // Monochrome Obsidian Accent
const Color forestDeep = Color(0xFF111113); // Deep Studio Graphite
const Color lime = Color(0xFF18181B); // Monochrome Primary Interactive
const Color limeBorder = Color(0xFF3F3F46);

const Color success = Color(0xFF16A34A);
const Color info = Color(0xFF3F3F46);
const Color warning = Color(0xFFD97706);
const Color warningFill = Color(0xFFFEF3C7);
const Color danger = Color(0xFFDC2626);

const Color cProtein = Color(0xFFE05263);
const Color cCarbs = Color(0xFFEA8C38);
const Color cFat = Color(0xFF3B82F6);
const Color cWater = Color(0xFF0EA5E9);
const Color cSteps = Color(0xFF10B981);

/// Adaptive monochrome flat design tokens for Light and Midnight Graphite Dark modes.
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
    canvas: Color(0xFFF5F5F7),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFFAFAFC),
    bezelOuter: Color(0xFFECECEF),
    tint: Color(0xFFF0F0F3),
    border: Color(0xFFE4E4E7),
    borderHighlight: Color(0xFFFFFFFF),
    ink: Color(0xFF18181B),
    inkSoft: Color(0xFF52525B),
    inkFaint: Color(0xFF71717A),
    accent: Color(0xFF18181B),
    onAccent: Color(0xFFFFFFFF),
    heroBg: Color(0xFFFFFFFF),
    heroBgDeep: Color(0xFFF4F4F6),
    heroBorder: Color(0xFFE4E4E7),
    heroInk: Color(0xFF18181B),
    lime: Color(0xFF18181B),
    limeBorder: Color(0xFF3F3F46),
    success: Color(0xFF16A34A),
    info: Color(0xFF3F3F46),
    warning: Color(0xFFD97706),
    warningFill: Color(0xFFFEF3C7),
    danger: Color(0xFFDC2626),
    dangerFill: Color(0xFFFEE2E2),
    protein: Color(0xFFE05263),
    carbs: Color(0xFFEA8C38),
    fat: Color(0xFF3B82F6),
    water: Color(0xFF0EA5E9),
    steps: Color(0xFF10B981),
  );

  static const HelpyTokens dark = HelpyTokens(
    canvas: Color(0xFF0A0A0C),
    surface: Color(0xFF151518),
    surfaceElevated: Color(0xFF1E1E22),
    bezelOuter: Color(0xFF111114),
    tint: Color(0xFF232328),
    border: Color(0xFF2C2C32),
    borderHighlight: Color(0x14FFFFFF),
    ink: Color(0xFFF4F4F5),
    inkSoft: Color(0xFFA1A1AA),
    inkFaint: Color(0xFF8E8E98),
    accent: Color(0xFFF4F4F5),
    onAccent: Color(0xFF111113),
    heroBg: Color(0xFF151518),
    heroBgDeep: Color(0xFF101012),
    heroBorder: Color(0xFF2C2C32),
    heroInk: Color(0xFFF4F4F5),
    lime: Color(0xFFF4F4F5),
    limeBorder: Color(0xFFD4D4D8),
    success: Color(0xFF30D158),
    info: Color(0xFFD4D4D8),
    warning: Color(0xFFF59E0B),
    warningFill: Color(0xFF261E10),
    danger: Color(0xFFFF453A),
    dangerFill: Color(0xFF2B1516),
    protein: Color(0xFFF87171),
    carbs: Color(0xFFFBBF24),
    fat: Color(0xFF60A5FA),
    water: Color(0xFF38BDF8),
    steps: Color(0xFF34D399),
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

/// Centralized spacing tokens (4dp grid).
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
}

/// Centralized corner radius tokens.
abstract final class AppRadius {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 24;
  static const double pill = 999;
}
