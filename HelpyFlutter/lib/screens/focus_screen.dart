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
  static const _wakeChannel = MethodChannel('helpy/screen_wake');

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

  @override
  void initState() {
    super.initState();
    final app = context.read<AppProvider>();
    _titleCtrl = TextEditingController(text: app.focusTitle);
    _lifecycle = AppLifecycleListener(onResume: _syncClock);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _ticker?.cancel();
    _saveDebounce?.cancel();
    _titleCtrl.dispose();
    _setKeepScreenOn(false);
    super.dispose();
  }

  Future<void> _setKeepScreenOn(bool enabled) async {
    try {
      await _wakeChannel.invokeMethod<void>('setKeepScreenOn', enabled);
    } catch (_) {}
  }

  void _adjustMinutes(int delta) {
    if (_running) return;
    final next = (_durationMinutes + delta).clamp(5, 120);
    _resetTimer(next);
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
      context.read<AppProvider>().saveFocusWorkspace(title: _titleCtrl.text);
    });
  }

  void _commitWorkspaceNow() {
    _saveDebounce?.cancel();
    if (!mounted) return;
    context.read<AppProvider>().saveFocusWorkspace(title: _titleCtrl.text);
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
      _setKeepScreenOn(false);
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
    _setKeepScreenOn(true);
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
    _setKeepScreenOn(false);
    _pushLandscapeState();
  }

  Future<void> _completeSession() async {
    _ticker?.cancel();
    setState(() {
      _running = false;
      _endAt = null;
      _remainingSeconds = 0;
    });
    _setKeepScreenOn(false);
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
    _commitWorkspaceNow();
    final notifier = ValueNotifier<({int seconds, bool running, String title})>(
      (seconds: _remainingSeconds, running: _running, title: _pinnedTitle),
    );
    _landscapeNotifier = notifier;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => _LandscapeFocusScreen(
          totalSeconds: _durationMinutes * 60,
          stateListenable: notifier,
          onToggle: _startOrPause,
          onReset: () => _resetTimer(),
        ),
      ),
    );
    _landscapeNotifier = null;
    notifier.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);

    return BezelCard(
      color: c.surface,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.push_pin_outlined, size: 17, color: c.accent),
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
                          hintText: 'Nombre anclado (opcional)',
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
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: c.ink,
                            ),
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
                  size: 18,
                  color: c.inkSoft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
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
          const SizedBox(height: 8),
          Semantics(
            label: 'Temporizador de enfoque $_pinnedTitle',
            value: _formatClock(_remainingSeconds),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!_running) ...[
                  OutlinedButton(
                    onPressed: _durationMinutes <= 5
                        ? null
                        : () => _adjustMinutes(-5),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.square(42),
                      padding: EdgeInsets.zero,
                    ),
                    child: const Tooltip(
                      message: 'Restar 5 minutos',
                      child: Text(
                        '-5',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _formatClock(_remainingSeconds),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 64,
                        height: 1.0,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -2.0,
                        color: c.ink,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
                if (!_running) ...[
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: _durationMinutes >= 120
                        ? null
                        : () => _adjustMinutes(5),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.square(42),
                      padding: EdgeInsets.zero,
                    ),
                    child: const Tooltip(
                      message: 'Sumar 5 minutos',
                      child: Text(
                        '+5',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: _progress,
              minHeight: 5,
              color: c.accent,
              backgroundColor: c.tint,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _startOrPause,
                  icon: Icon(
                    _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
                  label: Text(_running ? 'Pausar' : 'Iniciar'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () => _resetTimer(),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(50, 50),
                  padding: EdgeInsets.zero,
                ),
                child: const Tooltip(
                  message: 'Reiniciar temporizador',
                  child: Icon(Icons.refresh_rounded),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                tooltip: 'Modo horizontal pantalla completa',
                onPressed: _openLandscape,
                style: IconButton.styleFrom(
                  minimumSize: const Size(50, 50),
                  side: BorderSide(color: c.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.screen_rotation_rounded, size: 20),
              ),
            ],
          ),
        ],
      ),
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
  bool _hudVisible = true;
  Timer? _hudTimer;

  void _syncHudTimer(bool running) {
    _hudTimer?.cancel();
    if (!running) {
      if (!_hudVisible && mounted) setState(() => _hudVisible = true);
      return;
    }
    if (_hudVisible) {
      _hudTimer = Timer(const Duration(milliseconds: 3500), () {
        if (mounted && widget.stateListenable.value.running) {
          setState(() => _hudVisible = false);
        }
      });
    }
  }

  void _revealHud() {
    setState(() => _hudVisible = true);
    _syncHudTimer(widget.stateListenable.value.running);
  }

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    widget.stateListenable.addListener(_onStateChanged);
    _syncHudTimer(widget.stateListenable.value.running);
  }

  void _onStateChanged() {
    if (mounted) _syncHudTimer(widget.stateListenable.value.running);
  }

  @override
  void dispose() {
    _hudTimer?.cancel();
    widget.stateListenable.removeListener(_onStateChanged);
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
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _revealHud,
        child: SafeArea(
          child:
              ValueListenableBuilder<({int seconds, bool running, String title})>(
                valueListenable: widget.stateListenable,
                builder: (context, value, _) {
                  final progress = widget.totalSeconds <= 0
                      ? 0.0
                      : ((widget.totalSeconds - value.seconds) /
                                widget.totalSeconds)
                            .clamp(0.0, 1.0);
                  final mins = (value.seconds ~/ 60).toString().padLeft(
                    2,
                    '0',
                  );
                  final secs = (value.seconds % 60).toString().padLeft(2, '0');
                  final showControls = _hudVisible || !value.running;

                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: const Color(0xFF16161A),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: const Color(0xFF282830),
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  child: Text(
                                    value.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: fgSoft,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            AnimatedOpacity(
                              opacity: showControls ? 1.0 : 0.35,
                              duration: const Duration(milliseconds: 220),
                              child: Text(
                                '${(progress * 100).round()}% · ${value.running ? 'En curso' : 'En pausa'}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: fgSoft,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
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
                        AnimatedOpacity(
                          opacity: showControls ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 220),
                          child: IgnorePointer(
                            ignoring: !showControls,
                            child: Column(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    minHeight: 4.5,
                                    color: azureAccent,
                                    backgroundColor: const Color(0xFF1E1E24),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: 12,
                                  runSpacing: 8,
                                  children: [
                                    FilledButton.icon(
                                      onPressed: () {
                                        _revealHud();
                                        widget.onToggle();
                                      },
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
                                      label: Text(
                                        value.running ? 'Pausar' : 'Iniciar',
                                      ),
                                    ),
                                    OutlinedButton(
                                      onPressed: () {
                                        _revealHud();
                                        widget.onReset();
                                      },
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
                                    OutlinedButton.icon(
                                      onPressed: () => Navigator.pop(context),
                                      style: OutlinedButton.styleFrom(
                                        backgroundColor: Colors.transparent,
                                        foregroundColor: fgInk,
                                        side: const BorderSide(
                                          color: Color(0xFF2C2C34),
                                        ),
                                        minimumSize: const Size(106, 42),
                                      ),
                                      icon: const Icon(
                                        Icons.fullscreen_exit_rounded,
                                      ),
                                      label: const Text('Salir'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
        ),
      ),
    );
  }
}
