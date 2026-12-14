import 'package:flutter/material.dart';
import '../models/training_set.dart';
import '../theme/app_colors.dart';
import 'common_widgets.dart';
import 'exercise_character.dart';
import 'muscle_map.dart';

/// 60 FPS uniform-contrast 3-frame exercise demonstration loop with synced anatomy inset.
class AnimatedExercisePreview extends StatefulWidget {
  const AnimatedExercisePreview({
    super.key,
    required this.exercise,
    this.aspectRatio = 1.42,
    this.interactive = true,
  });

  final Exercise exercise;
  final double aspectRatio;
  final bool interactive;

  @override
  State<AnimatedExercisePreview> createState() =>
      _AnimatedExercisePreviewState();
}

class _AnimatedExercisePreviewState extends State<AnimatedExercisePreview>
    with SingleTickerProviderStateMixin {
  static const _normalDuration = Duration(milliseconds: 2400);
  static const _slowDuration = Duration(milliseconds: 4800);
  static const _keyframeStops = <double>[0.0, 0.5, 1.0];

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _normalDuration,
  );
  bool _playing = true;
  bool _slowMotion = false;
  int _manualStopIndex = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPlayback();
  }

  @override
  void didUpdateWidget(covariant AnimatedExercisePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id) {
      _controller.value = 0.0;
      _manualStopIndex = 0;
    }
    _syncPlayback();
  }

  void _syncPlayback() {
    _controller.duration = _slowMotion ? _slowDuration : _normalDuration;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final tickerEnabled = TickerMode.valuesOf(context).enabled;
    final shouldPlay = _playing && !disableAnimations && tickerEnabled;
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

  void _stepKeyframe() {
    setState(() {
      _playing = false;
      _manualStopIndex = (_manualStopIndex + 1) % _keyframeStops.length;
    });
    _syncPlayback();
    _controller.value = _keyframeStops[_manualStopIndex];
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _studioButton({
    required HelpyTokens c,
    required String tooltip,
    required VoidCallback onPressed,
    required Widget child,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: c.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onPressed,
          child: SizedBox(width: 34, height: 34, child: Center(child: child)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final studioBg = isDark ? c.surfaceElevated : c.tint;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final ex = widget.exercise;

    return BezelCard(
      padding: const EdgeInsets.all(10),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final phaseLabel = t < 0.5 ? 'Inicio' : 'Final';
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: widget.aspectRatio,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: studioBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: c.border),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Semantics(
                          label: '${ex.name}, $phaseLabel',
                          child: HelpyExerciseFrameStack(
                            exercise: ex,
                            progress: t,
                            padding: const EdgeInsets.fromLTRB(16, 16, 80, 34),
                          ),
                        ),
                        Positioned(
                          top: 8,
                          left: 8,
                          child: PillBadge(
                            label: phaseLabel,
                            background: c.surface,
                            foreground: c.accent,
                            borderColor: c.border,
                          ),
                        ),
                        if (widget.interactive)
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _studioButton(
                                  c: c,
                                  tooltip: _slowMotion
                                      ? 'Velocidad normal 1×'
                                      : 'Cámara lenta 0.5×',
                                  onPressed: () {
                                    setState(() => _slowMotion = !_slowMotion);
                                    if (_controller.isAnimating) {
                                      _controller.stop();
                                    }
                                    _syncPlayback();
                                  },
                                  child: Text(
                                    _slowMotion ? '0.5×' : '1×',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: _slowMotion ? c.accent : c.ink,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                _studioButton(
                                  c: c,
                                  tooltip:
                                      'Siguiente fase (Inicio / Medio / Pico)',
                                  onPressed: _stepKeyframe,
                                  child: Icon(
                                    Icons.skip_next_rounded,
                                    size: 18,
                                    color: c.ink,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                _studioButton(
                                  c: c,
                                  tooltip: _playing
                                      ? 'Pausar demostración'
                                      : 'Reproducir',
                                  onPressed: () {
                                    if (disableAnimations) {
                                      _stepKeyframe();
                                      return;
                                    }
                                    setState(() => _playing = !_playing);
                                    _syncPlayback();
                                  },
                                  child: Icon(
                                    disableAnimations
                                        ? Icons.swap_horiz_rounded
                                        : (_playing
                                              ? Icons.pause_rounded
                                              : Icons.play_arrow_rounded),
                                    size: 18,
                                    color: c.accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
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
                                exercise: ex,
                                width: 56,
                                height: 92,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 8,
                          bottom: 8,
                          right: 76,
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              _MuscleOverlayTag(
                                color: kMusclePrimaryHighlight,
                                label: ex.primary.label,
                                c: c,
                              ),
                              if (ex.secondary.isNotEmpty)
                                _MuscleOverlayTag(
                                  color: kMuscleSecondaryHighlight,
                                  label: ex.secondary.first.label,
                                  c: c,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: SizedBox(
                        height: 5,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ColoredBox(color: c.tint),
                            FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: t.clamp(0.06, 1.0),
                              child: ColoredBox(color: c.accent),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Tempo ${ex.tempo}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: c.inkSoft,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MuscleOverlayTag extends StatelessWidget {
  const _MuscleOverlayTag({
    required this.color,
    required this.label,
    required this.c,
  });

  final Color color;
  final String label;
  final HelpyTokens c;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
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
    );
  }
}
