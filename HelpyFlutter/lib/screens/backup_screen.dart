import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../providers/auth_provider.dart';
import '../services/cloud_backup.dart';
import '../services/connectivity_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';

/// "hoy, 6:40 PM", "ayer, 9:05 AM" o "20 de diciembre, 10:00 AM".
String formatBackupDate(DateTime at, DateTime now) {
  final clock = formatClock12(at);
  if (isSameDay(at, now)) return 'hoy, $clock';
  if (isSameDay(at, DateTime(now.year, now.month, now.day - 1))) {
    return 'ayer, $clock';
  }
  final year = at.year == now.year ? '' : ' de ${at.year}';
  return '${at.day} de ${kSpanishMonths[at.month - 1]}$year, $clock';
}

String _backupError(Object error) {
  if (error is FormatException) {
    return error.message == 'Unsupported backup'
        ? 'Esta copia es de una versión más nueva. Actualiza Helpy y vuelve a intentarlo.'
        : 'La copia está dañada. Tus registros de este teléfono no cambiaron.';
  }
  if (ConnectivityService.isNetworkError(error) || error is TimeoutException) {
    return 'Sin conexión. Inténtalo de nuevo cuando tengas internet.';
  }
  return 'No se pudo completar. Vuelve a iniciar sesión o inténtalo más tarde.';
}

/// Antes del alta mira si la cuenta ya tiene una copia, para que nadie empiece
/// de cero en un teléfono nuevo sin saber que puede recuperar lo suyo.
class BackupGate extends StatefulWidget {
  const BackupGate({super.key, required this.child});

  /// El alta, cuando no hay copia o la persona prefiere empezar de cero.
  final Widget child;

  @override
  State<BackupGate> createState() => _BackupGateState();
}

enum _GateStep { checking, found, failed, skipped }

class _BackupGateState extends State<BackupGate> {
  _GateStep _step = _GateStep.checking;
  BackupInfo? _info;
  bool _restoring = false;
  late final CloudBackup? _backup = context.read<AuthProvider>().backup;

  @override
  void initState() {
    super.initState();
    if (_backup == null) {
      _step = _GateStep.skipped;
    } else {
      unawaited(_check());
    }
  }

  Future<void> _check() async {
    setState(() => _step = _GateStep.checking);
    try {
      final info = await _backup!.info().timeout(const Duration(seconds: 10));
      if (!mounted) return;
      setState(() {
        _info = info;
        _step = info == null ? _GateStep.skipped : _GateStep.found;
      });
    } catch (_) {
      if (mounted) setState(() => _step = _GateStep.failed);
    }
  }

  Future<void> _restore() async {
    if (_restoring) return;
    setState(() => _restoring = true);
    final app = context.read<AppProvider>();
    try {
      await _backup!.restore();
      await app.refreshAll();
      // Una copia sin perfil no completa el alta: se sigue con ella.
      if (mounted && !app.hasOnboarded) {
        setState(() => _step = _GateStep.skipped);
      }
    } catch (error) {
      if (mounted) showToast(context, _backupError(error), error: true);
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  void _skip() => setState(() => _step = _GateStep.skipped);

  @override
  Widget build(BuildContext context) {
    if (_step == _GateStep.skipped) return widget.child;
    return Scaffold(
      body: SafeArea(
        child: ResponsiveBody(
          child: switch (_step) {
            _GateStep.failed => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  HelpyEmptyState(
                    icon: CupertinoIcons.cloud,
                    title: 'No pudimos buscar tu copia',
                    message:
                        'Si ya usabas Helpy en otro teléfono, conéctate a internet para recuperar tus registros.',
                    actionLabel: 'Reintentar',
                    onAction: _check,
                  ),
                  TextButton(
                    onPressed: _skip,
                    child: const Text('Seguir sin buscarla'),
                  ),
                ],
              ),
            ),
            _GateStep.found => _Found(
              info: _info!,
              busy: _restoring,
              onRestore: _restore,
              onSkip: _skip,
            ),
            _ => const Center(child: CupertinoActivityIndicator(radius: 12)),
          },
        ),
      ),
    );
  }
}

class _Found extends StatelessWidget {
  const _Found({
    required this.info,
    required this.busy,
    required this.onRestore,
    required this.onSkip,
  });

  final BackupInfo info;
  final bool busy;
  final VoidCallback onRestore;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    return RevealGroup(
      child: FillScroll(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Spacer(),
            Icon(CupertinoIcons.cloud_download, size: 56, color: c.ink),
            const SizedBox(height: 18),
            LetterReveal(
              'Encontramos tu copia',
              textAlign: TextAlign.center,
              style: text.headlineLarge,
            ),
            const SizedBox(height: 6),
            Text(
              'Guardada ${_preposition(info.savedAt)}. Recupérala y sigue donde lo dejaste.',
              textAlign: TextAlign.center,
              style: text.bodyLarge?.copyWith(color: c.inkSoft),
            ),
            const SizedBox(height: 26),
            Reveal(order: 4, child: BackupContents(info: info)),
            const Spacer(flex: 2),
            const SizedBox(height: 20),
            ActionPillButton(
              label: busy ? 'Recuperando' : 'Recuperar mi copia',
              busy: busy,
              onPressed: onRestore,
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: busy ? null : onSkip,
              style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
              child: const Text('Empezar de cero'),
            ),
            Text(
              'Si empiezas de cero, la copia sigue en tu cuenta. Podrás recuperarla en Perfil.',
              textAlign: TextAlign.center,
              style: text.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  static String _preposition(DateTime at) {
    final label = formatBackupDate(at, DateTime.now());
    return label.startsWith(RegExp(r'\d')) ? 'el $label' : label;
  }
}

/// Recuento de lo que trae una copia. Vacío en las copias antiguas.
class BackupContents extends StatelessWidget {
  const BackupContents({super.key, required this.info, this.color});

  final BackupInfo info;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final rows = [
      ('Comidas registradas', info.foods),
      ('Hábitos', info.habits),
      ('Entrenos', info.workouts),
    ].where((row) => row.$2 != null);
    if (rows.isEmpty) return const SizedBox.shrink();
    return GroupedSurface(
      color: color,
      children: [
        for (final (title, count) in rows)
          HelpyRow(title: title, value: '$count'),
      ],
    );
  }
}

/// Guardar, recuperar y automatizar la copia de la cuenta.
Future<void> showBackupSheet(BuildContext context) {
  final backup = context.read<AuthProvider>().backup;
  if (backup == null) return Future.value();
  return showHelpySheet<void>(
    context,
    title: 'Copia en la nube',
    subtitle: 'Tus registros, metas y hábitos, sin fotos.',
    builder: (_) => _BackupSheet(backup: backup),
  );
}

enum _BackupTask { save, restore }

class _BackupSheet extends StatefulWidget {
  const _BackupSheet({required this.backup});

  final CloudBackup backup;

  @override
  State<_BackupSheet> createState() => _BackupSheetState();
}

class _BackupSheetState extends State<_BackupSheet> {
  bool _loading = true;
  Object? _error;
  BackupInfo? _info;
  bool _automatic = false;
  bool _otherPhone = false;
  _BackupTask? _task;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final automatic = await widget.backup.automatic;
      final base = await widget.backup.lastSavedAt();
      final info = await widget.backup.info().timeout(
        const Duration(seconds: 10),
      );
      if (!mounted) return;
      setState(() {
        _info = info;
        _automatic = automatic;
        _otherPhone = info != null && info.savedAt != base;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _run(_BackupTask task) async {
    if (_task != null) return;
    setState(() => _task = task);
    final app = context.read<AppProvider>();
    try {
      final merges = task == _BackupTask.restore || _otherPhone;
      final info = switch (task) {
        _BackupTask.restore => await widget.backup.restore(),
        _BackupTask.save when _otherPhone => await widget.backup.mergeAndSave(),
        _BackupTask.save => await widget.backup.save(),
      };
      if (merges) await app.refreshAll();
      if (!mounted) return;
      Navigator.pop(context);
      showToast(
        context,
        info == null
            ? 'Tu cuenta todavía no tiene una copia.'
            : task == _BackupTask.restore
            ? 'Copia recuperada'
            : 'Copia guardada',
      );
    } on BackupFromOtherPhone catch (conflict) {
      // Cambió mientras la hoja estaba abierta: se explica y se deja elegir.
      if (!mounted) return;
      setState(() {
        _info = conflict.info;
        _otherPhone = true;
      });
    } catch (error) {
      if (!mounted) return;
      Navigator.pop(context);
      showToast(context, _backupError(error), error: true);
    } finally {
      if (mounted) setState(() => _task = null);
    }
  }

  Future<void> _setAutomatic(bool value) async {
    setState(() => _automatic = value);
    await widget.backup.setAutomatic(value);
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    if (_loading) {
      return const SizedBox(
        height: 160,
        child: Center(child: CupertinoActivityIndicator(radius: 12)),
      );
    }
    if (_error case final error?) {
      return HelpyEmptyState(
        icon: CupertinoIcons.cloud,
        title: 'No pudimos ver tu copia',
        message: _backupError(error),
        actionLabel: 'Reintentar',
        onAction: _load,
      );
    }
    final info = _info;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GroupedSurface(
          color: c.tint,
          children: [
            HelpyRow(
              title: 'Última copia',
              subtitle: info == null
                  ? 'Ninguna'
                  : formatBackupDate(info.savedAt, DateTime.now()),
            ),
            HelpySwitchRow(
              title: 'Guardar cada día',
              subtitle: 'Al abrir Helpy, si hay conexión',
              value: _automatic,
              onChanged: _setAutomatic,
            ),
          ],
        ),
        if (info != null && info.foods != null) ...[
          const SizedBox(height: 12),
          BackupContents(info: info, color: c.tint),
        ],
        if (_otherPhone) ...[
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'Esta copia se guardó desde otro teléfono. Al guardar se unen las dos: no se borra ni se repite nada.',
              style: text.bodyMedium,
            ),
          ),
        ],
        const SizedBox(height: 18),
        ActionPillButton(
          label: _otherPhone ? 'Unir y guardar' : 'Guardar ahora',
          busy: _task == _BackupTask.save,
          onPressed: _task == null ? () => _run(_BackupTask.save) : null,
        ),
        if (info != null) ...[
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _task == null ? () => _run(_BackupTask.restore) : null,
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 50)),
            child: _task == _BackupTask.restore
                ? const CupertinoActivityIndicator()
                : const Text('Recuperar en este teléfono'),
          ),
        ],
      ],
    );
  }
}
