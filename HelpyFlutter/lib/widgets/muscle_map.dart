import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_drawing/path_drawing.dart';
import '../models/training_set.dart';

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
    required this.selected,
    required this.loads,
    required this.onSelected,
  });

  final AnatomyView view;
  final Muscle selected;
  final Map<Muscle, double> loads;
  final ValueChanged<Muscle> onSelected;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => GestureDetector(
      excludeFromSemantics: true,
      onTapUp: (tap) {
        final position = Offset(
          view.origin + tap.localPosition.dx * AnatomyView.width / box.maxWidth,
          tap.localPosition.dy * AnatomyView.height / box.maxHeight,
        );
        if (view.pick(position) case final muscle?) onSelected(muscle);
      },
      child: CustomPaint(
        painter: _MusclePainter(view, selected, loads),
        child: const SizedBox.expand(),
      ),
    ),
  );
}

class _MusclePainter extends CustomPainter {
  const _MusclePainter(this.view, this.selected, this.loads);
  final AnatomyView view;
  final Muscle selected;
  final Map<Muscle, double> loads;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(
      size.width / AnatomyView.width,
      size.height / AnatomyView.height,
    );
    canvas.translate(-view.origin, 0);
    canvas.drawPath(view.outline, Paint()..color = const Color(0xFF1A3329));
    for (final part in view._parts) {
      final active = part.muscle == selected;
      final load = loads[part.muscle] ?? 0;
      final shade = (load / 3).clamp(0.0, 1.0);
      canvas.drawPath(
        part.shape,
        Paint()
          ..color = active
              ? const Color(0xFFE7F392)
              : Color.lerp(
                  const Color(0xFF28483B),
                  const Color(0xFF83C67C),
                  shade,
                )!,
      );
      canvas.drawPath(
        part.shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0xFF12261E),
      );
    }
    canvas.drawPath(
      view.outline,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF638876),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MusclePainter oldDelegate) =>
      oldDelegate.view != view ||
      oldDelegate.selected != selected ||
      oldDelegate.loads != loads;
}
