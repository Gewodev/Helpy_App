import 'package:flutter/material.dart';

const Color bg = Color(0xFFF5F5F7); // Apple Alabaster Studio
const Color surface = Color(0xFFFFFFFF); // Pure White
const Color ink = Color(0xFF1D1D1F); // Graphite Ink
const Color inkSoft = Color(0xFF6E6E73); // Secondary Gray
const Color inkFaint = Color(0xFF8E8E93); // Muted Metadata
const Color line = Color(0xFFE5E5EA); // Apple Hairline
const Color fill = Color(0xFFEFEFF4); // Soft Surface Fill
const Color accent = Color(0xFF1D1D1F); // Monochrome Graphite Accent
const Color forestDeep = Color(0xFF111214); // Deep Studio Graphite
const Color lime = Color(0xFF0071E3); // Apple Azure Interactive Highlight
const Color limeBorder = Color(0xFF005BB5);

const Color success = Color(0xFF34C759);
const Color info = Color(0xFF0071E3);
const Color warning = Color(0xFFD97706);
const Color warningFill = Color(0xFFFEF3C7);
const Color danger = Color(0xFFDC2626);

const Color cProtein = Color(0xFFE15B64);
const Color cCarbs = Color(0xFFE09132);
const Color cFat = Color(0xFF4E8DF5);
const Color cWater = Color(0xFF0A84FF);
const Color cSteps = Color(0xFF5E5CE6);

/// Adaptive Apple flat design tokens for Light and Midnight Graphite Dark modes.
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
    surfaceElevated: Color(0xFFFBFBFD),
    bezelOuter: Color(0xFFECEEF2),
    tint: Color(0xFFEFEFF4),
    border: Color(0xFFE5E5EA),
    borderHighlight: Color(0xFFFFFFFF),
    ink: Color(0xFF1D1D1F),
    inkSoft: Color(0xFF6E6E73),
    inkFaint: Color(0xFF8E8E93),
    accent: Color(0xFF1D1D1F),
    onAccent: Color(0xFFFFFFFF),
    heroBg: Color(0xFFFFFFFF),
    heroBgDeep: Color(0xFFF5F5F7),
    heroBorder: Color(0xFFE5E5EA),
    heroInk: Color(0xFF1D1D1F),
    lime: Color(0xFF0071E3),
    limeBorder: Color(0xFF005BB5),
    success: Color(0xFF34C759),
    info: Color(0xFF0071E3),
    warning: Color(0xFFD97706),
    warningFill: Color(0xFFFEF3C7),
    danger: Color(0xFFDC2626),
    dangerFill: Color(0xFFFEE2E2),
    protein: Color(0xFFE15B64),
    carbs: Color(0xFFE09132),
    fat: Color(0xFF4E8DF5),
    water: Color(0xFF0A84FF),
    steps: Color(0xFF5E5CE6),
  );

  static const HelpyTokens dark = HelpyTokens(
    canvas: Color(0xFF0A0A0C),
    surface: Color(0xFF161618),
    surfaceElevated: Color(0xFF1F1F22),
    bezelOuter: Color(0xFF121214),
    tint: Color(0xFF242428),
    border: Color(0xFF2C2C30),
    borderHighlight: Color(0x14FFFFFF),
    ink: Color(0xFFF5F5F7),
    inkSoft: Color(0xFF98989D),
    inkFaint: Color(0xFF6E6E73),
    accent: Color(0xFFF5F5F7),
    onAccent: Color(0xFF111113),
    heroBg: Color(0xFF161618),
    heroBgDeep: Color(0xFF111113),
    heroBorder: Color(0xFF2C2C30),
    heroInk: Color(0xFFF5F5F7),
    lime: Color(0xFF0A84FF),
    limeBorder: Color(0xFF3B9BFF),
    success: Color(0xFF30D158),
    info: Color(0xFF0A84FF),
    warning: Color(0xFFF59E0B),
    warningFill: Color(0xFF261E10),
    danger: Color(0xFFFF453A),
    dangerFill: Color(0xFF2B1516),
    protein: Color(0xFFFF6B73),
    carbs: Color(0xFFF5A642),
    fat: Color(0xFF64A0FF),
    water: Color(0xFF38A3FF),
    steps: Color(0xFF7D7AFF),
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
