import 'dart:async';
import 'package:flutter/material.dart';
import '../models/training_set.dart';
import '../theme/app_colors.dart';
import 'common_widgets.dart';

/// Loops between the two bundled exercise keyframes using a timer + crossfade,
/// pausing cleanly in reduced-motion mode or when toggled manually.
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

class _AnimatedExercisePreviewState extends State<AnimatedExercisePreview> {
  Timer? _timer;
  int _frame = 0;
  bool _playing = true;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant AnimatedExercisePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id) {
      _frame = 0;
    }
    _syncTimer();
  }

  void _syncTimer() {
    _timer?.cancel();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final tickerEnabled = TickerMode.valuesOf(context).enabled;
    if (!_playing || disableAnimations || !tickerEnabled) return;
    _timer = Timer.periodic(const Duration(milliseconds: 1400), (_) {
      if (!mounted) return;
      setState(() => _frame = _frame == 0 ? 1 : 0);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return AppCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          Stack(
            children: [
              AspectRatio(
                aspectRatio: widget.aspectRatio,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: AnimatedCrossFade(
                    firstChild: Image.asset(
                      widget.exercise.photo(0),
                      fit: BoxFit.contain,
                      width: double.infinity,
                      semanticLabel:
                          '${widget.exercise.name}, posición inicial',
                    ),
                    secondChild: Image.asset(
                      widget.exercise.photo(1),
                      fit: BoxFit.contain,
                      width: double.infinity,
                      semanticLabel: '${widget.exercise.name}, posición final',
                    ),
                    crossFadeState: _frame == 0
                        ? CrossFadeState.showFirst
                        : CrossFadeState.showSecond,
                    duration: Duration(
                      milliseconds: disableAnimations ? 0 : 220,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                left: 8,
                child: PillBadge(
                  label: _frame == 0 ? 'Inicio' : 'Final',
                  background: surface.withValues(alpha: 0.92),
                  foreground: accent,
                  borderColor: line,
                ),
              ),
              if (widget.interactive)
                Positioned(
                  top: 4,
                  right: 4,
                  child: IconButton.filledTonal(
                    tooltip: _playing ? 'Pausar demostración' : 'Reproducir',
                    onPressed: () {
                      setState(() {
                        if (disableAnimations) {
                          _frame = _frame == 0 ? 1 : 0;
                        } else {
                          _playing = !_playing;
                        }
                      });
                      _syncTimer();
                    },
                    style: IconButton.styleFrom(
                      backgroundColor: surface.withValues(alpha: 0.92),
                      foregroundColor: accent,
                      minimumSize: const Size.square(36),
                    ),
                    icon: Icon(
                      disableAnimations
                          ? Icons.swap_horiz_rounded
                          : (_playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded),
                      size: 18,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
