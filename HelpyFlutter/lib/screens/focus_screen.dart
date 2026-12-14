import 'dart:async';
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
  static const _presets = [5, 15, 25, 45, 60];
  static const _tags = [
    'Estudio',
    'Lectura',
    'Trabajo',
    'Idiomas',
    'Proyecto',
    'Repaso',
  ];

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
    final c = HelpyTokens.of(context);
    final app = context.watch<AppProvider>();
    final now = DateTime.now();
    final todaySessions = app.focusSessionsForDay(now);
    final todayMinutes = app.focusMinutesForDay(now);
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BezelCard(
          color: c.surface,
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    for (final tag in _tags)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(tag),
                          selected: _tag == tag,
                          onSelected: _running
                              ? null
                              : (_) => setState(() => _tag = tag),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Center(
                child: Text(
                  '$_tag · $_phaseLabel · ${(_progress * 100).round()}%',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: c.inkSoft,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Semantics(
                label: 'Temporizador de enfoque $_tag',
                value: _formatClock(_remainingSeconds),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _formatClock(_remainingSeconds),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 68,
                      height: 1.0,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -2.5,
                      color: c.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: _progress,
                  minHeight: 5,
                  color: c.accent,
                  backgroundColor: c.tint,
                ),
              ),
              const SizedBox(height: 18),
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
          color: c.tint,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.timer_outlined, color: c.accent, size: 21),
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
                        background: c.surface,
                        borderColor: c.border,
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
  Widget build(BuildContext context) {
    const bgCanvas = Color(0xFF0A0A0C);
    const fgInk = Color(0xFFF5F5F7);
    const fgSoft = Color(0xFFA1A1AA);
    const azureAccent = Color(0xFF0A84FF);
    return Scaffold(
      backgroundColor: bgCanvas,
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
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      PillBadge(
                        label: widget.tag,
                        icon: Icons.timer_outlined,
                        background: const Color(0xFF161618),
                        foreground: fgInk,
                        borderColor: const Color(0xFF2C2C32),
                      ),
                      const Spacer(),
                      Text(
                        '${(progress * 100).round()}% · ${value.running ? 'En curso' : 'En pausa'}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: fgSoft,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: Text(
                          '$mins:$secs',
                          style: const TextStyle(
                            fontSize: 140,
                            height: 1.0,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -4.0,
                            color: fgInk,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      color: azureAccent,
                      backgroundColor: const Color(0xFF1E1E24),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: widget.onToggle,
                        style: FilledButton.styleFrom(
                          backgroundColor: fgInk,
                          foregroundColor: bgCanvas,
                          minimumSize: const Size(136, 44),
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
                          foregroundColor: fgSoft,
                          side: const BorderSide(color: Color(0xFF2C2C34)),
                          minimumSize: const Size(52, 44),
                        ),
                        child: const Icon(Icons.refresh_rounded),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: fgInk,
                          side: const BorderSide(color: Color(0xFF2C2C34)),
                          minimumSize: const Size(110, 44),
                        ),
                        icon: const Icon(Icons.fullscreen_exit_rounded),
                        label: const Text('Salir'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
