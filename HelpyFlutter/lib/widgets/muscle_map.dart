import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_drawing/path_drawing.dart';
import '../models/training_set.dart';
import '../theme/app_colors.dart';

const kMusclePrimaryHighlight = Color(0xFFE03146);
const kMuscleSecondaryHighlight = Color(0xFF2563EB);

class AnatomyAtlas {
  AnatomyAtlas._(this.front, this.back);
  final AnatomyView front;
  final AnatomyView back;
  static Future<AnatomyAtlas>? _loading;
  static AnatomyAtlas? _loaded;

  static Future<AnatomyAtlas> load() {
    final cached = _loaded;
    return cached == null
        ? (_loading ??= _loadAsset())
        : SynchronousFuture(cached);
  }

  static Future<AnatomyAtlas> _loadAsset() async {
    try {
      final raw = await rootBundle.loadString('assets/anatomy/atlas.json');
      final data = jsonDecode(raw) as Map<String, dynamic>;
      return _loaded = AnatomyAtlas._(
        AnatomyView._parse(data['front'], 0),
        AnatomyView._parse(data['back'], 724),
      );
    } catch (_) {
      _loading = null;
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
    this.tiers,
    this.customColors,
    this.compactOutline = false,
  });

  final AnatomyView view;
  final Muscle? selected;
  final Map<Muscle, double> loads;
  final ValueChanged<Muscle>? onSelected;
  final Map<Muscle, MuscleTier>? tiers;
  final Map<Muscle, Color>? customColors;
  final bool compactOutline;

  @override
  Widget build(BuildContext context) {
    final tokens = HelpyTokens.of(context);
    final brightness = Theme.of(context).brightness;
    return LayoutBuilder(
      builder: (context, box) {
        final painter = CustomPaint(
          painter: _MusclePainter(
            view: view,
            selected: selected,
            loads: loads,
            tiers: tiers,
            customColors: customColors,
            compactOutline: compactOutline,
            tokens: tokens,
            brightness: brightness,
          ),
          child: const SizedBox.expand(),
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
    this.tiers,
    this.customColors,
    required this.compactOutline,
    required this.tokens,
    required this.brightness,
  });

  final AnatomyView view;
  final Muscle? selected;
  final Map<Muscle, double> loads;
  final Map<Muscle, MuscleTier>? tiers;
  final Map<Muscle, Color>? customColors;
  final bool compactOutline;
  final HelpyTokens tokens;
  final Brightness brightness;

  static const _restLight = Color(0xFFDDE1E8);
  static const _restDark = Color(0xFF2D323D);
  static const _lightAzure = Color(0xFF60A5FA);
  static const _moderateAmber = Color(0xFFF59E0B);
  static const _highCoral = Color(0xFFE03146);

  @override
  void paint(Canvas canvas, Size size) {
    final isDark = brightness == Brightness.dark;
    final bodyBase = isDark ? const Color(0xFF1F222A) : const Color(0xFFE9ECF2);
    final bodyStroke = isDark
        ? const Color(0xFF8C94A6)
        : const Color(0xFF5B6370);
    final restedColor = isDark ? _restDark : _restLight;
    final separatorColor = isDark
        ? const Color(0xFF14161B)
        : const Color(0xFFF5F6F8);
    final strokeW = compactOutline ? 1.8 : 2.3;

    canvas.save();
    canvas.scale(
      size.width / AnatomyView.width,
      size.height / AnatomyView.height,
    );
    canvas.translate(-view.origin, 0);

    canvas.drawPath(view.outline, Paint()..color = bodyBase);

    final selectedParts = <({Path shape, Color? custom})>[];
    for (final part in view._parts) {
      final muscle = part.muscle;
      final active = selected != null && muscle == selected;
      final custom = muscle == null ? null : customColors?[muscle];
      if (active) {
        selectedParts.add((shape: part.shape, custom: custom));
        continue;
      }

      final tier = muscle == null ? null : tiers?[muscle];
      final Color fillColor;
      if (custom != null) {
        fillColor = custom;
      } else if (tier != null && tier != MuscleTier.unranked) {
        fillColor = Color(tier.colorValue);
      } else {
        final load = (loads[muscle] ?? 0).clamp(0.0, 4.0);
        if (load <= 0.05) {
          fillColor = restedColor;
        } else if (load <= 1.2) {
          fillColor = Color.lerp(
            restedColor,
            _lightAzure,
            ((load - 0.05) / 1.15).clamp(0.0, 1.0),
          )!;
        } else if (load <= 2.4) {
          fillColor = Color.lerp(
            _lightAzure,
            _moderateAmber,
            ((load - 1.2) / 1.2).clamp(0.0, 1.0),
          )!;
        } else {
          fillColor = Color.lerp(
            _moderateAmber,
            _highCoral,
            ((load - 2.4) / 1.1).clamp(0.0, 1.0),
          )!;
        }
      }
      canvas.drawPath(part.shape, Paint()..color = fillColor);
      canvas.drawPath(
        part.shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW
          ..color = separatorColor,
      );
    }

    for (final entry in selectedParts) {
      canvas.drawPath(
        entry.shape,
        Paint()..color = entry.custom ?? tokens.lime,
      );
      canvas.drawPath(
        entry.shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = compactOutline ? 2.4 : 3.2
          ..color = isDark ? Colors.white : const Color(0xFF111216),
      );
    }

    canvas.drawPath(
      view.outline,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = compactOutline ? 1.8 : 2.4
        ..color = bodyStroke,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MusclePainter oldDelegate) =>
      oldDelegate.view != view ||
      oldDelegate.selected != selected ||
      oldDelegate.loads != loads ||
      oldDelegate.tiers != tiers ||
      oldDelegate.customColors != customColors ||
      oldDelegate.compactOutline != compactOutline ||
      oldDelegate.tokens != tokens ||
      oldDelegate.brightness != brightness;
}

class TierEmblemBadge extends StatelessWidget {
  const TierEmblemBadge({
    super.key,
    required this.tier,
    this.size = 32,
    this.showLabel = false,
  });

  final MuscleTier tier;
  final double size;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final emblem = SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _TierEmblemPainter(
          tier: tier,
          borderColor: Theme.of(context).brightness == Brightness.dark
              ? Colors.white.withValues(alpha: 0.28)
              : Colors.black.withValues(alpha: 0.16),
        ),
      ),
    );
    if (!showLabel) return emblem;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        emblem,
        const SizedBox(height: 4),
        Text(
          tier.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: tier == MuscleTier.unranked
                ? c.inkFaint
                : Color(tier.colorValue),
          ),
        ),
      ],
    );
  }
}

class _TierEmblemPainter extends CustomPainter {
  const _TierEmblemPainter({required this.tier, required this.borderColor});

  final MuscleTier tier;
  final Color borderColor;

  Path _polygonPath(
    Offset center,
    double r,
    int sides, {
    double rot = -math.pi / 2,
  }) {
    final path = Path();
    for (var i = 0; i < sides; i++) {
      final a = rot + (i * 2 * math.pi / sides);
      final pt = Offset(
        center.dx + math.cos(a) * r,
        center.dy + math.sin(a) * r,
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    return path..close();
  }

  Path _shapePath(Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.shortestSide * 0.44;
    final center = Offset(cx, cy);
    return switch (tier) {
      MuscleTier.unranked || MuscleTier.symmetric =>
        Path()..addOval(Rect.fromCircle(center: center, radius: r)),
      MuscleTier.iron => _polygonPath(center, r, 3),
      MuscleTier.bronze =>
        Path()
          ..moveTo(cx - r * 0.85, cy - r * 0.82)
          ..lineTo(cx + r * 0.85, cy - r * 0.82)
          ..lineTo(cx + r * 0.82, cy + r * 0.12)
          ..lineTo(cx, cy + r * 0.96)
          ..lineTo(cx - r * 0.82, cy + r * 0.12)
          ..close(),
      MuscleTier.silver => _polygonPath(center, r, 4, rot: 0),
      MuscleTier.gold => _polygonPath(center, r, 5),
      MuscleTier.platinum => _polygonPath(center, r, 8, rot: math.pi / 8),
      MuscleTier.emerald =>
        Path()
          ..moveTo(cx, cy - r)
          ..lineTo(cx + r * 0.78, cy - r * 0.45)
          ..lineTo(cx + r * 0.78, cy + r * 0.45)
          ..lineTo(cx, cy + r)
          ..lineTo(cx - r * 0.78, cy + r * 0.45)
          ..lineTo(cx - r * 0.78, cy - r * 0.45)
          ..close(),
      MuscleTier.diamond =>
        Path()
          ..moveTo(cx - r * 0.62, cy - r * 0.78)
          ..lineTo(cx + r * 0.62, cy - r * 0.78)
          ..lineTo(cx + r * 0.98, cy - r * 0.14)
          ..lineTo(cx, cy + r * 0.95)
          ..lineTo(cx - r * 0.98, cy - r * 0.14)
          ..close(),
      MuscleTier.champion =>
        Path()
          ..moveTo(cx - r * 0.86, cy - r * 0.84)
          ..lineTo(cx, cy - r * 0.46)
          ..lineTo(cx + r * 0.86, cy - r * 0.84)
          ..lineTo(cx + r * 0.82, cy + r * 0.16)
          ..lineTo(cx, cy + r * 0.96)
          ..lineTo(cx - r * 0.82, cy + r * 0.16)
          ..close(),
    };
  }

  @override
  void paint(Canvas canvas, Size size) {
    final shape = _shapePath(size);
    final fill = Color(tier.colorValue);
    canvas.drawPath(shape, Paint()..color = fill);
    canvas.drawPath(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = borderColor,
    );

    final cx = size.width / 2;
    final cy =
        size.height / 2 + (tier == MuscleTier.iron ? size.height * 0.06 : 0);
    final sr = size.shortestSide * 0.21;
    final ir = sr * 0.36;
    final star = Path();
    for (var i = 0; i < 8; i++) {
      final a = -math.pi / 2 + i * math.pi / 4;
      final rad = i.isEven ? sr : ir;
      final pt = Offset(cx + math.cos(a) * rad, cy + math.sin(a) * rad);
      if (i == 0) {
        star.moveTo(pt.dx, pt.dy);
      } else {
        star.lineTo(pt.dx, pt.dy);
      }
    }
    star.close();
    canvas.drawPath(star, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _TierEmblemPainter oldDelegate) =>
      oldDelegate.tier != tier || oldDelegate.borderColor != borderColor;
}

class ExerciseMuscleMiniMap extends StatelessWidget {
  const ExerciseMuscleMiniMap({
    super.key,
    required this.exercise,
    this.width = 44,
    this.height = 72,
    this.atlas,
  });

  final Exercise exercise;
  final double width;
  final double height;
  final AnatomyAtlas? atlas;

  Widget _buildView(AnatomyAtlas resolved) {
    final view = isPosteriorPrimaryMuscle(exercise.primary)
        ? resolved.back
        : resolved.front;
    final colors = <Muscle, Color>{
      for (final m in exercise.secondary) m: kMuscleSecondaryHighlight,
      exercise.primary: kMusclePrimaryHighlight,
    };
    return SizedBox(
      width: width,
      height: height,
      child: MuscleMap(
        view: view,
        loads: const {},
        customColors: colors,
        compactOutline: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final direct = atlas;
    if (direct != null) return _buildView(direct);
    return FutureBuilder<AnatomyAtlas>(
      future: AnatomyAtlas.load(),
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (data == null) return SizedBox(width: width, height: height);
        return _buildView(data);
      },
    );
  }
}
