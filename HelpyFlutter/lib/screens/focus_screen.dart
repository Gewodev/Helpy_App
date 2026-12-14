import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../services/music_launcher_service.dart';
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

  final _customUrlCtrl = TextEditingController();
  int _durationMinutes = 25;
  int _remainingSeconds = 25 * 60;
  String _tag = _tags.first;
  bool _running = false;
  bool _useSpotify = true;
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
    _customUrlCtrl.dispose();
    super.dispose();
  }

  double get _progress {
    final total = _durationMinutes * 60;
    if (total <= 0) return 0;
    return ((total - _remainingSeconds) / total).clamp(0.0, 1.0);
  }

  int get _treeStage {
    final p = _progress;
    if (p >= 0.99) return 4;
    if (p >= 0.7) return 3;
    if (p >= 0.4) return 2;
    if (p >= 0.15) return 1;
    return 0;
  }

  String _formatClock(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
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

  Future<void> _launchMusic(String url) async {
    final opened = await MusicLauncherService.instance.openUrl(url);
    if (!mounted) return;
    if (!opened) {
      showToast(
        context,
        'Usa un enlace válido de Spotify o YouTube Music instalado en tu teléfono.',
        error: true,
      );
    }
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
              const SizedBox(height: 18),
              CircularProgressRing(
                progress: _progress,
                size: 194,
                strokeWidth: 10,
                color: accent,
                trackColor: fill,
                semanticsLabel: 'Progreso del temporizador de enfoque',
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 96,
                          height: 82,
                          child: CustomPaint(
                            painter: _ForestTreePainter(
                              stage: _treeStage,
                              progress: _progress,
                              darkBackground: false,
                            ),
                          ),
                        ),
                        Text(
                          _formatClock(_remainingSeconds),
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1,
                            color: ink,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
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
                  const Icon(Icons.timelapse_rounded, color: accent, size: 21),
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
                        icon: Icons.spa_outlined,
                        background: surface,
                        borderColor: line,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.headphones_rounded, color: accent, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('Música de enfoque', style: text.titleLarge),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Abre tus listas directamente en Spotify o YouTube Music.',
                style: text.bodyMedium,
              ),
              const SizedBox(height: 10),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: true, label: Text('Spotify')),
                  ButtonSegment(value: false, label: Text('YouTube Music')),
                ],
                selected: {_useSpotify},
                onSelectionChanged: (v) =>
                    setState(() => _useSpotify = v.single),
              ),
              const SizedBox(height: 10),
              for (final playlist in focusPlaylists) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: DecoratedBox(
                    decoration: BoxDecoration(
                      color: fill,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(
                        _useSpotify
                            ? Icons.graphic_eq_rounded
                            : Icons.play_circle_outline_rounded,
                        color: accent,
                      ),
                    ),
                  ),
                  title: Text(playlist.title, style: text.titleMedium),
                  subtitle: Text(playlist.subtitle),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 19),
                  onTap: () => _launchMusic(
                    _useSpotify
                        ? playlist.spotifyUrl
                        : playlist.youtubeMusicUrl,
                  ),
                ),
              ],
              const Divider(),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _customUrlCtrl,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'Enlace propio (Spotify o YT Music)',
                        hintText: 'https://open.spotify.com/...',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Abrir enlace musical',
                    onPressed: () => _launchMusic(_customUrlCtrl.text),
                    style: IconButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: surface,
                      minimumSize: const Size.square(50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded),
                  ),
                ],
              ),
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
          final stage = progress >= 0.99
              ? 4
              : progress >= 0.7
              ? 3
              : progress >= 0.4
              ? 2
              : progress >= 0.15
              ? 1
              : 0;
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
                        icon: Icons.spa_outlined,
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
                              foregroundColor: forestDeep,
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
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: CustomPaint(
                        painter: _ForestTreePainter(
                          stage: stage,
                          progress: progress,
                          darkBackground: true,
                        ),
                      ),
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

class _ForestTreePainter extends CustomPainter {
  const _ForestTreePainter({
    required this.stage,
    required this.progress,
    required this.darkBackground,
  });

  final int stage;
  final double progress;
  final bool darkBackground;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final baseY = size.height * 0.86;
    final lineStroke = darkBackground
        ? surface.withValues(alpha: 0.72)
        : accent;
    final leafPrimary = darkBackground
        ? lime.withValues(alpha: 0.88)
        : accent.withValues(alpha: 0.85);
    final leafSecondary = darkBackground
        ? const Color(0xFF7BB789)
        : success.withValues(alpha: 0.75);

    // Horizon baseline (restrained architectural ground line)
    canvas.drawLine(
      Offset(cx - size.width * 0.28, baseY),
      Offset(cx + size.width * 0.28, baseY),
      Paint()
        ..color = lineStroke.withValues(alpha: 0.28)
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );

    if (stage == 0) {
      // Minimalist seed bud at horizon
      final seed = Path()
        ..moveTo(cx, baseY - size.height * 0.20)
        ..cubicTo(
          cx + size.width * 0.08,
          baseY - size.height * 0.12,
          cx + size.width * 0.07,
          baseY - size.height * 0.02,
          cx,
          baseY - 2,
        )
        ..cubicTo(
          cx - size.width * 0.07,
          baseY - size.height * 0.02,
          cx - size.width * 0.08,
          baseY - size.height * 0.12,
          cx,
          baseY - size.height * 0.20,
        );
      canvas.drawPath(seed, Paint()..color = leafSecondary);
      return;
    }

    final growth = (0.45 + progress * 0.55).clamp(0.45, 1.0);
    final stemHeight = size.height * (0.28 + stage * 0.095) * growth;
    final topY = baseY - stemHeight;

    // Fine botanical stem
    canvas.drawLine(
      Offset(cx, baseY),
      Offset(cx, topY),
      Paint()
        ..color = lineStroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );

    void drawLeaf(double y, double dir, double len, double tilt, Color color) {
      final tipX = cx + dir * len;
      final tipY = y - len * tilt;
      final leaf = Path()
        ..moveTo(cx, y)
        ..quadraticBezierTo(
          cx + dir * len * 0.48,
          y - len * (0.42 + tilt * 0.4),
          tipX,
          tipY,
        )
        ..quadraticBezierTo(
          cx + dir * len * 0.52,
          y + len * (0.14 - tilt * 0.3),
          cx,
          y,
        );
      canvas.drawPath(leaf, Paint()..color = color);
    }

    // Symmetrical botanical leaf pairs by stage (1..4)
    final pairs = stage.clamp(1, 3);
    for (var i = 0; i < pairs; i++) {
      final y = baseY - stemHeight * (0.34 + i * 0.25);
      final span = size.width * (0.23 - i * 0.035);
      final color = i.isEven ? leafPrimary : leafSecondary;
      drawLeaf(y, -1, span, 0.45, color);
      drawLeaf(y - size.height * 0.03, 1, span * 0.95, 0.48, leafSecondary);
    }

    if (stage >= 3) {
      // Apical crown leaf pointing upward
      final crown = Path()
        ..moveTo(cx, topY)
        ..cubicTo(
          cx - size.width * 0.08,
          topY - size.height * 0.08,
          cx - size.width * 0.05,
          topY - size.height * 0.16,
          cx,
          topY - size.height * 0.19,
        )
        ..cubicTo(
          cx + size.width * 0.05,
          topY - size.height * 0.16,
          cx + size.width * 0.08,
          topY - size.height * 0.08,
          cx,
          topY,
        );
      canvas.drawPath(
        crown,
        Paint()..color = stage == 4 ? leafPrimary : leafSecondary,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ForestTreePainter oldDelegate) =>
      oldDelegate.stage != stage ||
      oldDelegate.progress != progress ||
      oldDelegate.darkBackground != darkBackground;
}
