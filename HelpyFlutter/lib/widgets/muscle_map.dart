import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_drawing/path_drawing.dart';
import '../models/training_set.dart';
import '../theme/app_colors.dart';

const kMusclePrimaryHighlight = Color(0xFFE03146);
const kMuscleSecondaryHighlight = Color(0xFF2563EB);
const kMuscleStabilizerHighlight = Color(0xFF16A34A);

class AnatomyAtlas {
  AnatomyAtlas._(this.front, this.back, this.sex);
  final AnatomyView front;
  final AnatomyView back;
  final String sex;
  static final Map<String, Future<AnatomyAtlas>> _loading = {};
  static final Map<String, AnatomyAtlas> _loaded = {};

  static String _normalizeSex(String? sex) =>
      (sex ?? 'M').trim().toUpperCase() == 'F' ? 'F' : 'M';

  static Future<AnatomyAtlas> load({String? sex}) {
    final key = _normalizeSex(sex);
    final cached = _loaded[key];
    return cached == null
        ? (_loading[key] ??= _loadAsset(key))
        : SynchronousFuture(cached);
  }

  static Future<AnatomyAtlas> _loadAsset(String key) async {
    final path = key == 'F'
        ? 'assets/anatomy/atlas_female.json'
        : 'assets/anatomy/atlas.json';
    try {
      final raw = await rootBundle.loadString(path);
      final data = jsonDecode(raw) as Map<String, dynamic>;
      return _loaded[key] = AnatomyAtlas._(
        AnatomyView._parse(data['front'], 0),
        AnatomyView._parse(data['back'], 724),
        key,
      );
    } catch (_) {
      _loading.remove(key);
      rethrow;
    }
  }
}

class AnatomyView {
  AnatomyView._(this.origin, this.outline, this._parts);
  static const width = 724.0;
  static const height = 1448.0;
  final double origin;
  final Path outline;
  final List<({Muscle? muscle, Path shape, Rect bounds})> _parts;

  static const _slugs = {
    'chest': Muscle.chest,
    'obliques': Muscle.obliques,
    'abs': Muscle.core,
    'biceps': Muscle.biceps,
    'triceps': Muscle.triceps,
    'trapezius': Muscle.traps,
    'deltoids': Muscle.shoulders,
    'adductors': Muscle.adductors,
    'quadriceps': Muscle.quads,
    'calves': Muscle.calves,
    'forearm': Muscle.forearms,
    'upper-back': Muscle.upperBack,
    'lower-back': Muscle.lowerBack,
    'gluteal': Muscle.glutes,
    'hamstring': Muscle.hamstrings,
  };

  factory AnatomyView._parse(dynamic data, double origin) {
    final view = data as Map<String, dynamic>;
    final parts = <({Muscle? muscle, Path shape, Rect bounds})>[];
    final zones = view['zones'] as Map<String, dynamic>;
    for (final zone in zones.entries) {
      for (final path in (zone.value as List).cast<String>()) {
        final shape = parseSvgPathData(path);
        parts.add((
          muscle: _slugs[zone.key],
          shape: shape,
          bounds: shape.getBounds(),
        ));
      }
    }
    return AnatomyView._(
      origin,
      parseSvgPathData(view['outline'] as String),
      parts,
    );
  }

  late final Set<Muscle> muscles = {for (final part in _parts) ?part.muscle};

  Muscle? pick(Offset point) {
    Muscle? closest;
    var proximity = double.infinity;
    for (final part in _parts) {
      final muscle = part.muscle;
      if (muscle == null || !part.bounds.inflate(14).contains(point)) continue;
      if (part.shape.contains(point)) return muscle;
      final distance = (part.bounds.center - point).distanceSquared;
      if (distance < proximity) {
        closest = muscle;
        proximity = distance;
      }
    }
    return closest;
  }
}

class MuscleMap extends StatelessWidget {
  const MuscleMap({
    super.key,
    required this.view,
    this.selected,
    required this.loads,
    this.onSelected,
    this.intensities,
    this.customColors,
    this.compactOutline = false,
  });

  final AnatomyView view;
  final Muscle? selected;
  final Map<Muscle, double> loads;
  final ValueChanged<Muscle>? onSelected;
  final Map<Muscle, MuscleIntensity>? intensities;
  final Map<Muscle, Color>? customColors;
  final bool compactOutline;

  @override
  Widget build(BuildContext context) {
    final tokens = HelpyTokens.of(context);
    final brightness = Theme.of(context).brightness;
    return LayoutBuilder(
      builder: (context, box) {
        final painter = RepaintBoundary(
          child: CustomPaint(
            isComplex: true,
            willChange: false,
            painter: _MusclePainter(
              view: view,
              selected: selected,
              loads: loads,
              intensities: intensities,
              customColors: customColors,
              compactOutline: compactOutline,
              tokens: tokens,
              brightness: brightness,
            ),
            child: const SizedBox.expand(),
          ),
        );
        final callback = onSelected;
        if (callback == null) return painter;
        return GestureDetector(
          excludeFromSemantics: true,
          onTapUp: (tap) {
            final position = Offset(
              view.origin +
                  tap.localPosition.dx * AnatomyView.width / box.maxWidth,
              tap.localPosition.dy * AnatomyView.height / box.maxHeight,
            );
            if (view.pick(position) case final muscle?) callback(muscle);
          },
          child: painter,
        );
      },
    );
  }
}

class _MusclePainter extends CustomPainter {
  const _MusclePainter({
    required this.view,
    required this.selected,
    required this.loads,
    this.intensities,
    this.customColors,
    required this.compactOutline,
    required this.tokens,
    required this.brightness,
  });

  final AnatomyView view;
  final Muscle? selected;
  final Map<Muscle, double> loads;
  final Map<Muscle, MuscleIntensity>? intensities;
  final Map<Muscle, Color>? customColors;
  final bool compactOutline;
  final HelpyTokens tokens;
  final Brightness brightness;

  static const _restLight = Color(0xFFDFE4EC);
  static const _restDark = Color(0xFF2B313E);
  static const _lightAzure = Color(0xFF60A5FA);
  static const _moderateAmber = Color(0xFFF59E0B);
  static const _highCoral = Color(0xFFE03146);

  Color _fillForMuscle(
    Muscle? muscle, {
    required Color? custom,
    required Color restedColor,
    required bool isDark,
  }) {
    if (custom != null) return custom;
    final intensity = muscle == null ? null : intensities?[muscle];
    if (intensity != null) {
      if (intensity == MuscleIntensity.none) return restedColor;
      final base = Color(intensity.colorValue);
      return isDark ? base.withValues(alpha: 0.92) : base;
    }
    final load = (loads[muscle] ?? 0).clamp(0.0, 4.0);
    if (load <= 0.05) return restedColor;
    if (load <= 1.2) {
      return Color.lerp(
        restedColor,
        _lightAzure,
        ((load - 0.05) / 1.15).clamp(0.0, 1.0),
      )!;
    }
    if (load <= 2.4) {
      return Color.lerp(
        _lightAzure,
        _moderateAmber,
        ((load - 1.2) / 1.2).clamp(0.0, 1.0),
      )!;
    }
    return Color.lerp(
      _moderateAmber,
      _highCoral,
      ((load - 2.4) / 1.1).clamp(0.0, 1.0),
    )!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final isDark = brightness == Brightness.dark;
    final bodyBase = isDark ? const Color(0xFF1C2029) : const Color(0xFFEDF0F5);
    final bodyStroke = isDark
        ? const Color(0xFF8E98AD)
        : const Color(0xFF475060);
    final restedColor = isDark ? _restDark : _restLight;
    final separatorColor = isDark
        ? const Color(0xFF14171E)
        : const Color(0xFFF6F7FA);
    final strokeW = compactOutline ? 1.5 : 2.1;

    canvas.save();
    canvas.scale(
      size.width / AnatomyView.width,
      size.height / AnatomyView.height,
    );
    canvas.translate(-view.origin, 0);

    canvas.drawPath(view.outline, Paint()..color = bodyBase);

    final fillPaint = Paint()..style = PaintingStyle.fill;
    final sepPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = separatorColor;
    final selectedParts = <({Path shape, Color fill})>[];
    for (final part in view._parts) {
      final muscle = part.muscle;
      final active = selected != null && muscle == selected;
      final custom = muscle == null ? null : customColors?[muscle];
      final fillColor = _fillForMuscle(
        muscle,
        custom: custom,
        restedColor: restedColor,
        isDark: isDark,
      );
      if (active) {
        selectedParts.add((
          shape: part.shape,
          fill: fillColor == restedColor
              ? tokens.accent.withValues(alpha: isDark ? 0.55 : 0.35)
              : fillColor,
        ));
        continue;
      }

      fillPaint.color = fillColor;
      canvas.drawPath(part.shape, fillPaint);
      canvas.drawPath(part.shape, sepPaint);
    }

    for (final entry in selectedParts) {
      canvas.drawPath(entry.shape, Paint()..color = entry.fill);
      canvas.drawPath(
        entry.shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = compactOutline ? 2.6 : 3.4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = isDark ? Colors.white : const Color(0xFF111216),
      );
    }

    canvas.drawPath(
      view.outline,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = compactOutline ? 1.7 : 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = bodyStroke,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MusclePainter oldDelegate) =>
      oldDelegate.view != view ||
      oldDelegate.selected != selected ||
      !mapEquals(oldDelegate.loads, loads) ||
      !mapEquals(oldDelegate.intensities, intensities) ||
      !mapEquals(oldDelegate.customColors, customColors) ||
      oldDelegate.compactOutline != compactOutline ||
      oldDelegate.tokens != tokens ||
      oldDelegate.brightness != brightness;
}
