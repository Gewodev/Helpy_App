import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';

class FocusView extends StatefulWidget {
  const FocusView({super.key, this.active = true});

  final bool active;

  @override
  State<FocusView> createState() => _FocusViewState();
}

class _FocusViewState extends State<FocusView> {
  static const _presets = [5, 15, 25, 45, 60];

  int _durationMinutes = 25;
  int _remainingSeconds = 25 * 60;
  bool _running = false;
  bool _editingTitle = false;
  DateTime? _endAt;
  Timer? _ticker;
  Timer? _saveDebounce;
  late final TextEditingController _titleCtrl;
  ValueNotifier<({int seconds, bool running, String title})>?
  _landscapeNotifier;
  late final AppLifecycleListener _lifecycle;
  bool _keepingAwake = false;

  @override
  void initState() {
    super.initState();
    final app = context.read<AppProvider>();
    _titleCtrl = TextEditingController(text: app.focusTitle);
    _lifecycle = AppLifecycleListener(
      onPause: () => _syncWakeLock(enable: false),
      onResume: () {
        _syncClock();
        _syncWakeLock();
      },
    );
  }

  @override
  void didUpdateWidget(covariant FocusView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active != oldWidget.active) _syncWakeLock();
  }

  void _syncWakeLock({bool enable = true}) {
    final shouldStayAwake = enable && _running && widget.active;
    if (_keepingAwake == shouldStayAwake) return;
    _keepingAwake = shouldStayAwake;
    unawaited(
      WakelockPlus.toggle(enable: shouldStayAwake).catchError((Object _) {}),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _syncWakeLock(enable: false);
    _ticker?.cancel();
    _saveDebounce?.cancel();
    _titleCtrl.dispose();
    super.dispose();
  }

  String get _pinnedTitle {
    final trimmed = _titleCtrl.text.trim();
    return trimmed.isEmpty ? 'Bloque de enfoque' : trimmed;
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
    if (_remainingSeconds == 0) return 'Completado';
    if (_remainingSeconds < _durationMinutes * 60) return 'En pausa';
    return 'Listo';
  }

  void _pushLandscapeState() {
    final notifier = _landscapeNotifier;
    if (notifier != null) {
      notifier.value = (
        seconds: _remainingSeconds,
        running: _running,
        title: _pinnedTitle,
      );
    }
  }

  void _scheduleWorkspaceSave() {
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      _commitWorkspaceNow();
    });
  }

  void _commitWorkspaceNow() {
    _saveDebounce?.cancel();
    if (!mounted) return;
    final app = context.read<AppProvider>();
    final title = _titleCtrl.text.trim();
    if (app.focusTitle == title) return;
    unawaited(
      app.saveFocusWorkspace(title: title).catchError((Object _) {
        if (mounted) {
          showToast(context, 'No se pudo guardar el nombre.', error: true);
        }
      }),
    );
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
    } else if (next != _remainingSeconds) {
      setState(() => _remainingSeconds = next);
      _pushLandscapeState();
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
      _syncWakeLock();
      _pushLandscapeState();
      return;
    }
    if (_editingTitle) {
      setState(() => _editingTitle = false);
      _commitWorkspaceNow();
    }
    if (_remainingSeconds <= 0) {
      _remainingSeconds = _durationMinutes * 60;
    }
    _endAt = DateTime.now().add(Duration(seconds: _remainingSeconds));
    setState(() => _running = true);
    _syncWakeLock();
    _pushLandscapeState();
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
    _syncWakeLock();
    _pushLandscapeState();
  }

  Future<void> _completeSession() async {
    _ticker?.cancel();
    setState(() {
      _running = false;
      _endAt = null;
      _remainingSeconds = 0;
    });
    _syncWakeLock();
    _pushLandscapeState();
    try {
      await context.read<AppProvider>().addFocusSession(
        label: _pinnedTitle,
        durationMinutes: _durationMinutes,
        treeStage: 4,
      );
      if (mounted) {
        HapticFeedback.mediumImpact();
        showToast(context, 'Bloque completado ($_durationMinutes min).');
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
    if (_landscapeNotifier != null) return;
    _commitWorkspaceNow();
    final notifier = ValueNotifier<({int seconds, bool running, String title})>(
      (seconds: _remainingSeconds, running: _running, title: _pinnedTitle),
    );
    _landscapeNotifier = notifier;
    try {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => _LandscapeFocusScreen(
            totalSeconds: _durationMinutes * 60,
            stateListenable: notifier,
            onToggle: _startOrPause,
            onReset: _resetTimer,
          ),
        ),
      );
    } finally {
      _landscapeNotifier = null;
      notifier.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final clock = Semantics(
      label: 'Temporizador de enfoque $_pinnedTitle',
      value: _formatClock(_remainingSeconds),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          _formatClock(_remainingSeconds),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 68,
            height: 1,
            fontWeight: FontWeight.w800,
            letterSpacing: -2.5,
            color: c.ink,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BezelCard(
          color: c.surface,
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.push_pin_outlined, size: 16, color: c.inkSoft),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _editingTitle
                        ? TextField(
                            controller: _titleCtrl,
                            maxLength: 48,
                            autofocus: true,
                            textCapitalization: TextCapitalization.sentences,
                            onChanged: (_) => _scheduleWorkspaceSave(),
                            onSubmitted: (_) {
                              setState(() => _editingTitle = false);
                              _commitWorkspaceNow();
                            },
                            decoration: const InputDecoration(
                              hintText: 'Nombre del bloque',
                              isDense: true,
                              counterText: '',
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                            ),
                          )
                        : InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: _running
                                ? null
                                : () => setState(() => _editingTitle = true),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Text(
                                _pinnedTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                          ),
                  ),
                  IconButton(
                    tooltip: _editingTitle ? 'Fijar nombre' : 'Editar nombre',
                    onPressed: _running && !_editingTitle
                        ? null
                        : () {
                            if (_editingTitle) {
                              setState(() => _editingTitle = false);
                              _commitWorkspaceNow();
                            } else {
                              setState(() => _editingTitle = true);
                            }
                          },
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      _editingTitle ? Icons.check_rounded : Icons.edit_outlined,
                      size: 17,
                      color: c.inkSoft,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Center(
                child: Text(
                  '$_phaseLabel · ${(_progress * 100).round()}%',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: c.inkSoft,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              if (_running)
                clock
              else
                PopupMenuButton<int>(
                  tooltip: 'Cambiar duración',
                  onSelected: _resetTimer,
                  position: PopupMenuPosition.under,
                  itemBuilder: (_) => [
                    for (final minutes in _presets)
                      CheckedPopupMenuItem(
                        value: minutes,
                        checked: minutes == _durationMinutes,
                        child: Text('$minutes min'),
                      ),
                  ],
                  child: clock,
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
                      label: Text(
                        _running
                            ? 'Pausar'
                            : _phaseLabel == 'En pausa'
                            ? 'Reanudar'
                            : 'Iniciar',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.outlined(
                    tooltip: 'Reiniciar temporizador',
                    onPressed: () => _resetTimer(),
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                  IconButton.outlined(
                    tooltip: 'Modo horizontal pantalla completa',
                    onPressed: _openLandscape,
                    icon: const Icon(Icons.screen_rotation_rounded, size: 20),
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
    required this.totalSeconds,
    required this.stateListenable,
    required this.onToggle,
    required this.onReset,
  });

  final int totalSeconds;
  final ValueNotifier<({int seconds, bool running, String title})>
  stateListenable;
  final VoidCallback onToggle;
  final VoidCallback onReset;

  @override
  State<_LandscapeFocusScreen> createState() => _LandscapeFocusScreenState();
}

class _LandscapeFocusScreenState extends State<_LandscapeFocusScreen> {
  Timer? _idleTimer;
  bool _showControls = true;
  bool _wasRunning = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    widget.stateListenable.addListener(_onTimerStateChanged);
    _onTimerStateChanged();
  }

  void _onTimerStateChanged() {
    final running = widget.stateListenable.value.running;
    if (_wasRunning == running) return;
    _wasRunning = running;
    _showControlsForInteraction();
  }

  void _showControlsForInteraction() {
    if (!_showControls) setState(() => _showControls = true);
    _idleTimer?.cancel();
    if (_wasRunning) {
      _idleTimer = Timer(const Duration(seconds: 4), () {
        setState(() => _showControls = false);
      });
    }
  }

  @override
  void dispose() {
    _idleTimer?.cancel();
    widget.stateListenable.removeListener(_onTimerStateChanged);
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
        child: ValueListenableBuilder<({int seconds, bool running, String title})>(
          valueListenable: widget.stateListenable,
          builder: (context, value, _) {
            final progress = widget.totalSeconds <= 0
                ? 0.0
                : ((widget.totalSeconds - value.seconds) / widget.totalSeconds)
                      .clamp(0.0, 1.0);
            final mins = (value.seconds ~/ 60).toString().padLeft(2, '0');
            final secs = (value.seconds % 60).toString().padLeft(2, '0');

            return Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (_) => _showControlsForInteraction(),
              onPointerMove: (_) => _showControlsForInteraction(),
              onPointerHover: (_) => _showControlsForInteraction(),
              child: Semantics(
                onTap: _showControls ? null : _showControlsForInteraction,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_showControls)
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                value.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: fgInk,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Flexible(
                              child: Text(
                                '${(progress * 100).round()}% · ${value.running ? 'En curso' : 'En pausa'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: fgSoft,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Salir del modo horizontal',
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(
                                Icons.fullscreen_exit_rounded,
                                color: fgInk,
                              ),
                            ),
                          ],
                        ),
                      if (_showControls) const SizedBox(height: 6),
                      Expanded(
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.contain,
                            child: Text(
                              '$mins:$secs',
                              style: const TextStyle(
                                fontSize: 148,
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
                      if (_showControls) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 4.5,
                            color: azureAccent,
                            backgroundColor: const Color(0xFF1E1E24),
                          ),
                        ),
                        const SizedBox(height: 10),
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
                                minimumSize: const Size(132, 42),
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
                                side: const BorderSide(
                                  color: Color(0xFF2C2C34),
                                ),
                                minimumSize: const Size(50, 42),
                              ),
                              child: const Tooltip(
                                message: 'Reiniciar temporizador',
                                child: Icon(Icons.refresh_rounded),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
