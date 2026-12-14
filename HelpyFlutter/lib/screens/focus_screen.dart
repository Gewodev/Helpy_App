import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';

class FocusView extends StatefulWidget {
  const FocusView({super.key});

  @override
  State<FocusView> createState() => _FocusViewState();
}

class _FocusViewState extends State<FocusView> {
  static const _presets = [15, 25, 45, 60];
  static const _tags = ['Estudio', 'Trabajo', 'Lectura', 'Proyecto'];

  int _durationMinutes = 25;
  int _remainingSeconds = 25 * 60;
  String _tag = _tags.first;
  bool _running = false;
  DateTime? _endAt;
  Timer? _ticker;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _syncClock);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _ticker?.cancel();
    super.dispose();
  }

  double get _progress {
    final total = _durationMinutes * 60;
    if (total <= 0) return 0;
    return ((total - _remainingSeconds) / total).clamp(0.0, 1.0);
  }

  String _formatClock(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String get _phaseLabel {
    if (_running) return 'En curso';
    if (_remainingSeconds < _durationMinutes * 60) return 'En pausa';
    return 'Listo';
  }

  void _syncClock() {
    final endAt = _endAt;
    if (!_running || endAt == null || !mounted) return;
    final diff = endAt.difference(DateTime.now());
    final next = (diff.inMilliseconds / 1000).ceil().clamp(
      0,
      _durationMinutes * 60,
    );
    if (next == 0) {
      _completeSession();
    } else {
      setState(() => _remainingSeconds = next);
    }
  }

  void _startOrPause() {
    if (_running) {
      _ticker?.cancel();
      _syncClock();
      setState(() {
        _running = false;
        _endAt = null;
      });
      return;
    }
    if (_remainingSeconds <= 0) {
      _remainingSeconds = _durationMinutes * 60;
    }
    _endAt = DateTime.now().add(Duration(seconds: _remainingSeconds));
    setState(() => _running = true);
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _syncClock();
    });
  }

  void _resetTimer([int? minutes]) {
    _ticker?.cancel();
    final nextMin = minutes ?? _durationMinutes;
    setState(() {
      _running = false;
      _endAt = null;
      _durationMinutes = nextMin;
      _remainingSeconds = nextMin * 60;
    });
  }

  Future<void> _completeSession() async {
    _ticker?.cancel();
    setState(() {
      _running = false;
      _endAt = null;
      _remainingSeconds = 0;
    });
    try {
      await context.read<AppProvider>().addFocusSession(
        label: _tag,
        durationMinutes: _durationMinutes,
        treeStage: 4,
      );
      if (mounted) {
        HapticFeedback.mediumImpact();
        showToast(
          context,
          'Sesión de enfoque guardada ($_durationMinutes min).',
        );
      }
    } catch (_) {
      if (mounted) {
        showToast(
          context,
          'No se pudo guardar la sesión de enfoque.',
          error: true,
        );
      }
    }
  }

  Future<void> _openLandscape() async {
    final notifier = ValueNotifier<({int seconds, bool running})>((
      seconds: _remainingSeconds,
      running: _running,
    ));
    Timer? mirror;
    if (_running) {
      mirror = Timer.periodic(const Duration(milliseconds: 500), (_) {
        if (!mounted) return;
        notifier.value = (seconds: _remainingSeconds, running: _running);
      });
    }
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => _LandscapeFocusScreen(
          tag: _tag,
          totalSeconds: _durationMinutes * 60,
          stateListenable: notifier,
          onToggle: () {
            _startOrPause();
            mirror?.cancel();
            if (_running) {
              mirror = Timer.periodic(const Duration(milliseconds: 500), (_) {
                if (mounted) {
                  notifier.value = (
                    seconds: _remainingSeconds,
                    running: _running,
                  );
                }
              });
            }
            notifier.value = (seconds: _remainingSeconds, running: _running);
          },
          onReset: () {
            _resetTimer();
            mirror?.cancel();
            notifier.value = (seconds: _remainingSeconds, running: _running);
          },
        ),
      ),
    );
    mirror?.cancel();
    notifier.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final now = DateTime.now();
    final todaySessions = app.focusSessionsForDay(now);
    final todayMinutes = app.focusMinutesForDay(now);
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          color: surface,
          elevated: true,
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  for (final tag in _tags)
                    ChoiceChip(
                      label: Text(tag),
                      selected: _tag == tag,
                      onSelected: _running
                          ? null
                          : (_) => setState(() => _tag = tag),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Semantics(
                label: 'Temporizador de enfoque $_tag',
                value: _formatClock(_remainingSeconds),
                child: _ChronographDial(
                  size: 204,
                  progress: _progress,
                  darkBackground: false,
                  clock: _formatClock(_remainingSeconds),
                  status: '$_phaseLabel · ${(_progress * 100).round()}%',
                ),
              ),
              const SizedBox(height: 16),
              if (!_running) ...[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final m in _presets)
                      ChoiceChip(
                        label: Text('$m min'),
                        selected: _durationMinutes == m,
                        onSelected: (_) => _resetTimer(m),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _startOrPause,
                      icon: Icon(
                        _running
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                      ),
                      label: Text(_running ? 'Pausar' : 'Iniciar'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () => _resetTimer(),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(52, 50),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    child: const Tooltip(
                      message: 'Reiniciar temporizador',
                      child: Icon(Icons.refresh_rounded),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _openLandscape,
                icon: const Icon(Icons.screen_rotation_rounded, size: 19),
                label: const Text('Modo horizontal pantalla completa'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          color: fill,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.timer_outlined, color: accent, size: 21),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Registro de enfoque de hoy',
                      style: text.titleLarge,
                    ),
                  ),
                  PillBadge(label: '$todayMinutes min'),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                todaySessions.isEmpty
                    ? 'Completa un bloque para registrar tu progreso diario.'
                    : '${todaySessions.length} ${todaySessions.length == 1 ? 'sesión completada' : 'sesiones completadas'} hoy.',
                style: text.bodyMedium,
              ),
              if (todaySessions.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final s in todaySessions.take(8))
                      PillBadge(
                        label: '${s.label} · ${s.durationMinutes}m',
                        icon: Icons.timer_outlined,
                        background: surface,
                        borderColor: line,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ChronographDial extends StatelessWidget {
  const _ChronographDial({
    required this.size,
    required this.progress,
    required this.darkBackground,
    required this.clock,
    required this.status,
  });

  final double size;
  final double progress;
  final bool darkBackground;
  final String clock;
  final String status;

  @override
  Widget build(BuildContext context) {
    final textColor = darkBackground ? surface : ink;
    final subColor = darkBackground ? surface.withValues(alpha: 0.78) : inkSoft;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _ChronographDialPainter(
          progress: progress,
          darkBackground: darkBackground,
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    clock,
                    style: TextStyle(
                      fontSize: 42,
                      height: 1.0,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.4,
                      color: textColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    status,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: subColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChronographDialPainter extends CustomPainter {
  const _ChronographDialPainter({
    required this.progress,
    required this.darkBackground,
  });

  final double progress;
  final bool darkBackground;

  @override
  void paint(Canvas canvas, Size size) {
    final clamped = progress.isFinite ? progress.clamp(0.0, 1.0) : 0.0;
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = (math.min(size.width, size.height) / 2) - 4;
    if (outerR <= 16) return;

    final trackColor = darkBackground ? surface.withValues(alpha: 0.16) : fill;
    final tickColor = darkBackground ? surface.withValues(alpha: 0.25) : line;
    final majorTickColor = darkBackground
        ? lime.withValues(alpha: 0.65)
        : inkSoft.withValues(alpha: 0.45);
    final arcColor = darkBackground ? lime : accent;

    // Subtle precision 60-second bezel ticks
    for (var i = 0; i < 60; i++) {
      final angle = -math.pi / 2 + (2 * math.pi * i / 60);
      final major = i % 5 == 0;
      final rOut = outerR;
      final rIn = outerR - (major ? 9 : 4.5);
      canvas.drawLine(
        Offset(
          center.dx + rIn * math.cos(angle),
          center.dy + rIn * math.sin(angle),
        ),
        Offset(
          center.dx + rOut * math.cos(angle),
          center.dy + rOut * math.sin(angle),
        ),
        Paint()
          ..color = major ? majorTickColor : tickColor
          ..strokeWidth = major ? 2.0 : 1.1
          ..strokeCap = StrokeCap.round,
      );
    }

    final ringR = outerR - 18;
    canvas.drawCircle(
      center,
      ringR,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9,
    );

    if (clamped > 0) {
      final sweep = 2 * math.pi * clamped;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: ringR),
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..color = arcColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round,
      );

      final tipAngle = -math.pi / 2 + sweep;
      final tip = Offset(
        center.dx + ringR * math.cos(tipAngle),
        center.dy + ringR * math.sin(tipAngle),
      );
      canvas.drawCircle(
        tip,
        5.5,
        Paint()..color = darkBackground ? surface : lime,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ChronographDialPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.darkBackground != darkBackground;
}

class _LandscapeFocusScreen extends StatefulWidget {
  const _LandscapeFocusScreen({
    required this.tag,
    required this.totalSeconds,
    required this.stateListenable,
    required this.onToggle,
    required this.onReset,
  });

  final String tag;
  final int totalSeconds;
  final ValueNotifier<({int seconds, bool running})> stateListenable;
  final VoidCallback onToggle;
  final VoidCallback onReset;

  @override
  State<_LandscapeFocusScreen> createState() => _LandscapeFocusScreenState();
}

class _LandscapeFocusScreenState extends State<_LandscapeFocusScreen> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: forestDeep,
    body: SafeArea(
      child: ValueListenableBuilder<({int seconds, bool running})>(
        valueListenable: widget.stateListenable,
        builder: (context, value, _) {
          final progress = widget.totalSeconds <= 0
              ? 0.0
              : ((widget.totalSeconds - value.seconds) / widget.totalSeconds)
                    .clamp(0.0, 1.0);
          final mins = (value.seconds ~/ 60).toString().padLeft(2, '0');
          final secs = (value.seconds % 60).toString().padLeft(2, '0');

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PillBadge(
                        label: widget.tag,
                        icon: Icons.timer_outlined,
                        background: accent,
                        foreground: lime,
                      ),
                      const SizedBox(height: 12),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '$mins:$secs',
                          style: const TextStyle(
                            fontSize: 82,
                            height: 1.0,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -3,
                            color: surface,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          color: lime,
                          backgroundColor: accent,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed: widget.onToggle,
                            style: FilledButton.styleFrom(
                              backgroundColor: lime,
                              foregroundColor: ink,
                              minimumSize: const Size(130, 44),
                            ),
                            icon: Icon(
                              value.running
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                            ),
                            label: Text(value.running ? 'Pausar' : 'Iniciar'),
                          ),
                          OutlinedButton(
                            onPressed: widget.onReset,
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              foregroundColor: surface,
                              side: BorderSide(
                                color: surface.withValues(alpha: 0.35),
                              ),
                              minimumSize: const Size(48, 44),
                            ),
                            child: const Icon(Icons.refresh_rounded),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              foregroundColor: surface,
                              side: BorderSide(
                                color: surface.withValues(alpha: 0.35),
                              ),
                              minimumSize: const Size(100, 44),
                            ),
                            icon: const Icon(Icons.fullscreen_exit_rounded),
                            label: const Text('Salir'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  flex: 2,
                  child: Center(
                    child: LayoutBuilder(
                      builder: (_, box) {
                        final dialSize = math.min(box.maxWidth, box.maxHeight);
                        return _ChronographDial(
                          size: dialSize.clamp(120.0, 220.0),
                          progress: progress,
                          darkBackground: true,
                          clock: '${(progress * 100).round()}%',
                          status: value.running ? 'Enfoque' : 'Pausa',
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}
