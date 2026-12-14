import 'package:flutter/material.dart';
import '../models/training_set.dart';
import '../theme/app_colors.dart';
import 'muscle_map.dart';

/// Shared 3-frame continuous adaptive-ink exercise video-loop stack (`0 -> 2 -> 1`).
class HelpyExerciseFrameStack extends StatelessWidget {
  const HelpyExerciseFrameStack({
    super.key,
    required this.exercise,
    required this.progress,
    this.padding = const EdgeInsets.all(10),
  });

  final Exercise exercise;
  final double progress;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final t = progress.clamp(0.0, 1.0);
    final double w0;
    final double w2;
    final double w1;
    if (t <= 0.5) {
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
              child: ColorFiltered(
                colorFilter: ColorFilter.mode(c.ink, BlendMode.srcIn),
                child: Image.asset(
                  exercise.photo(index),
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                  filterQuality: FilterQuality.medium,
                  excludeFromSemantics: true,
                ),
              ),
            ),
          ),
        );
      }
      return Positioned.fill(
        child: Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Padding(
            padding: padding,
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(c.ink, BlendMode.srcIn),
              child: Image.asset(
                exercise.photo(index),
                fit: BoxFit.contain,
                gaplessPlayback: true,
                filterQuality: FilterQuality.medium,
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [frame(0, w0), frame(2, w2), frame(1, w1)],
    );
  }
}

/// 60 FPS uniform-contrast exercise player for guided workout sets & rest cards.
class HelpyExerciseFigure extends StatefulWidget {
  const HelpyExerciseFigure({
    super.key,
    required this.exercise,
    this.height = 172,
    this.animate = true,
    this.showMuscleInset = true,
  });

  final Exercise exercise;
  final double height;
  final bool animate;
  final bool showMuscleInset;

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
    final shouldPlay = widget.animate && !disableAnimations && tickerEnabled;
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
    final studioBg = isDark ? c.surfaceElevated : c.tint;
    final showInset = widget.showMuscleInset && widget.height >= 136;

    return Semantics(
      label: 'Demostración anatómica de ${widget.exercise.name}',
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: studioBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.border),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(17),
            child: Stack(
              fit: StackFit.expand,
              children: [
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) => HelpyExerciseFrameStack(
                    exercise: widget.exercise,
                    progress: _controller.value,
                    padding: EdgeInsets.fromLTRB(
                      14,
                      10,
                      showInset ? 74 : 14,
                      12,
                    ),
                  ),
                ),
                if (showInset) ...[
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: c.border),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: ExerciseMuscleMiniMap(
                          exercise: widget.exercise,
                          width: 52,
                          height: 84,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 8,
                    bottom: 8,
                    right: 74,
                    child: Align(
                      alignment: Alignment.bottomLeft,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: c.border),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                  color: kMusclePrimaryHighlight,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  widget.exercise.primary.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: c.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
