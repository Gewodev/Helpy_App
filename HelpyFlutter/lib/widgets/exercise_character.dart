import 'package:flutter/material.dart';
import '../models/training_set.dart';
import '../theme/app_colors.dart';
import 'muscle_map.dart';

/// Exercises with Helpy full-color faceless vector anatomy artwork (`0` = start, `1` = peak).
const Set<String> kFullColorAnatomyExerciseIds = {
  'Barbell_Bench_Press_-_Medium_Grip',
  'Barbell_Squat',
  'Dumbbell_Bench_Press',
  'Incline_Dumbbell_Press',
  'Close_Grip_Bench_Press',
  'Pushups',
  'Decline_Pushups',
  'Diamond_Pushups',
  'Pec_Deck',
  'Cable_Fly',
  'Bench_Dips',
  'Barbell_Deadlift',
  'Romanian_Deadlift',
  'Sumo_Deadlift',
  'Pullups',
  'Chinups',
  'Wide-Grip_Lat_Pulldown',
  'Bent_Over_Barbell_Row',
  'One_Arm_Dumbbell_Row',
  'Inverted_Row',
  'Seated_Cable_Rows',
  'Chest_Supported_Row',
  'Straight_Arm_Pulldown',
  'Dumbbell_Shoulder_Press',
  'Arnold_Press',
  'Pike_Pushups',
  'Side_Lateral_Raise',
  'Front_Raise',
  'Barbell_Shrug',
};

bool isFullColorExerciseAsset(String assetPath) {
  final fileName = assetPath.split('/').last;
  final clean = fileName.replaceFirst(RegExp(r'-[012]\.webp$'), '');
  return kFullColorAnatomyExerciseIds.contains(clean);
}

/// Renders 1-color Light/Dark native anatomy sprites directly, and adapts monochrome
/// CC BY-SA vector line art cleanly to Light & Dark surface ink contrast.
Widget helpyExerciseArtwork(
  BuildContext context,
  Exercise exercise,
  int position, {
  double? width,
  double? height,
  int? cacheWidth,
  BoxFit fit = BoxFit.contain,
  FilterQuality filterQuality = FilterQuality.medium,
}) {
  final c = HelpyTokens.of(context);
  final fallback = Center(
    child: Icon(Icons.fitness_center_rounded, color: c.inkSoft),
  );
  if (!exercise.hasAnimatedPreview) {
    return SizedBox(width: width, height: height, child: fallback);
  }

  final assetPath = exercise.photo(position);
  final isFullColor = isFullColorExerciseAsset(assetPath);
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final resolvedPath = isFullColor && isDark
      ? assetPath.replaceFirstMapped(
          RegExp(r'-([012])\.webp$'),
          (m) => '-dark-${m[1]}.webp',
        )
      : assetPath;
  final image = Image.asset(
    resolvedPath,
    width: width,
    height: height,
    fit: fit,
    cacheWidth: cacheWidth,
    gaplessPlayback: true,
    filterQuality: filterQuality,
    excludeFromSemantics: true,
    errorBuilder: (_, _, _) =>
        SizedBox(width: width, height: height, child: fallback),
  );
  if (isFullColor) {
    return image;
  }
  return ColorFiltered(
    colorFilter: ColorFilter.mode(HelpyTokens.of(context).ink, BlendMode.srcIn),
    child: image,
  );
}

/// Clear 1-color anatomical legend matching the primary trained muscle highlight.
class ExerciseMuscleLegend extends StatelessWidget {
  const ExerciseMuscleLegend({
    super.key,
    required this.exercise,
    this.compact = false,
  });

  final Exercise exercise;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryDot = isDark
        ? const Color(0xFFFF375F)
        : kMusclePrimaryHighlight;

    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: c.border),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 8 : 10,
              vertical: compact ? 3 : 4,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: compact ? 7 : 8,
                  height: compact ? 7 : 8,
                  decoration: BoxDecoration(
                    color: primaryDot,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    compact
                        ? exercise.primary.label
                        : 'Músculo principal: ${exercise.primary.label}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: compact ? 10.5 : 11,
                      fontWeight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Shared 3-frame continuous cel-shaded exercise demonstration stack (`0 -> 2 -> 1`).
class HelpyExerciseFrameStack extends StatelessWidget {
  const HelpyExerciseFrameStack({
    super.key,
    required this.exercise,
    required this.progress,
    this.padding = const EdgeInsets.all(6),
  });

  final Exercise exercise;
  final double progress;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final t = progress.clamp(0.0, 1.0);
    final isFullColor = kFullColorAnatomyExerciseIds.contains(exercise.id);
    final double w0;
    final double w2;
    final double w1;
    if (isFullColor) {
      final p = Curves.easeInOutCubic.transform(t);
      w0 = 1.0 - p;
      w2 = 0.0;
      w1 = p;
    } else if (t <= 0.5) {
      final p = Curves.easeInOutCubic.transform(t * 2.0);
      w0 = 1.0 - p;
      w2 = p;
      w1 = 0.0;
    } else {
      final p = Curves.easeInOutCubic.transform((t - 0.5) * 2.0);
      w0 = 0.0;
      w2 = 1.0 - p;
      w1 = p;
    }

    Widget frame(int index, double opacity) {
      if (opacity <= 0.005) {
        // Keep texture mounted at opacity 0 so keyframe swaps never flash.
        return Positioned.fill(
          child: Opacity(
            opacity: 0,
            child: Padding(
              padding: padding,
              child: helpyExerciseArtwork(context, exercise, index),
            ),
          ),
        );
      }
      return Positioned.fill(
        child: Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Padding(
            padding: padding,
            child: helpyExerciseArtwork(context, exercise, index),
          ),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: isFullColor
          ? [frame(0, w0), frame(1, w1)]
          : [frame(0, w0), frame(2, w2), frame(1, w1)],
    );
  }
}

/// 60 FPS cel-shaded exercise player for guided workout sets, warmups & cooldowns.
class HelpyExerciseFigure extends StatefulWidget {
  const HelpyExerciseFigure({
    super.key,
    required this.exercise,
    this.height,
    this.animate = true,
    this.showLegend = true,
    this.borderless = false,
  });

  final Exercise exercise;
  final double? height;
  final bool animate;
  final bool showLegend;
  final bool borderless;

  @override
  State<HelpyExerciseFigure> createState() => _HelpyExerciseFigureState();
}

class _HelpyExerciseFigureState extends State<HelpyExerciseFigure>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPlayback();
  }

  @override
  void didUpdateWidget(covariant HelpyExerciseFigure oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id) {
      _controller.value = 0.0;
    }
    _syncPlayback();
  }

  void _syncPlayback() {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final tickerEnabled = TickerMode.valuesOf(context).enabled;
    final shouldPlay =
        widget.exercise.hasAnimatedPreview &&
        widget.animate &&
        !disableAnimations &&
        tickerEnabled;
    if (shouldPlay) {
      if (!_controller.isAnimating) {
        _controller.repeat(reverse: true);
      }
    } else {
      if (_controller.isAnimating) {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final studioBg = isDark ? const Color(0xFF1D222C) : const Color(0xFFF2F4F8);

    final figureBody = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Center(
            child: !widget.exercise.hasAnimatedPreview
                ? helpyExerciseArtwork(context, widget.exercise, 0)
                : AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) => HelpyExerciseFrameStack(
                      exercise: widget.exercise,
                      progress: _controller.value,
                      padding: widget.borderless
                          ? const EdgeInsets.all(4)
                          : const EdgeInsets.fromLTRB(8, 8, 8, 4),
                    ),
                  ),
          ),
        ),
        if (widget.showLegend)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 2, 8, 8),
            child: ExerciseMuscleLegend(
              exercise: widget.exercise,
              compact: true,
            ),
          ),
      ],
    );

    final content = widget.borderless
        ? figureBody
        : DecoratedBox(
            decoration: BoxDecoration(
              color: studioBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: c.border),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(17),
              child: figureBody,
            ),
          );

    return Semantics(
      label: widget.exercise.hasAnimatedPreview
          ? 'Demostración anatómica de ${widget.exercise.name}'
          : widget.exercise.name,
      child: widget.height != null
          ? SizedBox(
              height: widget.height,
              width: double.infinity,
              child: content,
            )
          : SizedBox.expand(child: content),
    );
  }
}
