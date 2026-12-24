import 'package:flutter/material.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import 'common_widgets.dart';

String formatKg(double value) =>
    '${value.toStringAsFixed(1).replaceAll('.', ',')} kg';

/// "Hoy", "Ayer", "Hace 3 días" o la fecha.
String relativeDayLabel(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(date.year, date.month, date.day);
  final diff = today.difference(target).inDays;
  if (diff == 0) return 'Hoy';
  if (diff == 1) return 'Ayer';
  return '${date.day}/${date.month}';
}

/// Hoja para registrar peso, y estatura si la persona la sigue.
Future<void> showWeightSheet(BuildContext context, AppProvider app) async {
  final showHeight = app.profile.shouldShowHeightTracking;
  final last = app.weightHistory.isNotEmpty ? app.weightHistory.last : null;
  var weight = app.profile.weight;
  var height = app.profile.height;
  var bodyFat = app.profile.bodyFatPct;
  var pickedDate = DateTime.now();
  var saving = false;

  await showHelpySheet<void>(
    context,
    title: showHeight ? 'Registrar peso y estatura' : 'Registrar peso',
    subtitle: last == null
        ? null
        : 'Último: ${formatKg(last.weight)} · ${relativeDayLabel(last.date)}',
    builder: (sheet) => StatefulBuilder(
      builder: (sheetContext, setModal) {
        final c = HelpyTokens.of(sheetContext);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HelpyNumberWheel(
              value: weight,
              min: 30,
              max: 250,
              decimal: true,
              unit: 'kg',
              height: showHeight ? 150 : 190,
              onChanged: (v) => weight = v,
            ),
            if (showHeight) ...[
              const SizedBox(height: 8),
              HelpyNumberWheel(
                value: height,
                min: 100,
                max: 240,
                unit: 'cm',
                height: 150,
                onChanged: (v) => height = v,
              ),
            ],
            const SizedBox(height: 12),
            GroupedSurface(
              color: c.tint,
              children: [
                HelpyRow(
                  title: 'Fecha',
                  value: relativeDayLabel(pickedDate),
                  onTap: () async {
                    final now = DateTime.now();
                    final next = await showHelpyDatePicker(
                      sheetContext,
                      title: 'Fecha del registro',
                      initialDate: pickedDate,
                      firstDate: DateTime(now.year - 2),
                      lastDate: now,
                    );
                    if (next == null || !sheetContext.mounted) return;
                    setModal(
                      () => pickedDate = DateTime(
                        next.year,
                        next.month,
                        next.day,
                        12,
                      ),
                    );
                  },
                ),
                if (!app.profile.isTeenPlan)
                  HelpyRow(
                    title: 'Grasa corporal',
                    subtitle: 'Opcional. Afina el cálculo de tu gasto',
                    value: bodyFat == null
                        ? 'Sin dato'
                        : '${bodyFat!.round()}%',
                    onTap: () async {
                      final next = await _pickBodyFat(sheetContext, bodyFat);
                      if (next == null || !sheetContext.mounted) return;
                      setModal(() => bodyFat = next.value);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 18),
            ActionPillButton(
              label: saving ? 'Guardando…' : 'Guardar registro',
              busy: saving,
              onPressed: saving
                  ? null
                  : () async {
                      setModal(() => saving = true);
                      try {
                        if (bodyFat != app.profile.bodyFatPct) {
                          await app.saveProfile(
                            app.profile.copyWith(
                              weight: weight,
                              height: height,
                              bodyFatPct: bodyFat,
                            ),
                            weightDate: pickedDate,
                          );
                        } else {
                          await app.logBodyMetrics(
                            weight: weight,
                            height: height,
                            date: pickedDate,
                          );
                        }
                        if (sheetContext.mounted) Navigator.pop(sheet);
                      } catch (_) {
                        if (sheetContext.mounted) {
                          setModal(() => saving = false);
                          showToast(
                            sheetContext,
                            'No se pudieron guardar las medidas.',
                            error: true,
                          );
                        }
                      }
                    },
            ),
          ],
        );
      },
    ),
  );
}

/// Devuelve nulo si se cierra sin elegir, o un valor que puede ser nulo
/// cuando la persona quita el dato.
Future<({double? value})?> _pickBodyFat(BuildContext context, double? current) {
  var picked = (current ?? 20).clamp(4, 60).toDouble();
  return showHelpySheet<({double? value})>(
    context,
    title: 'Grasa corporal',
    builder: (sheet) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HelpyNumberWheel(
          value: picked,
          min: 4,
          max: 60,
          unit: '%',
          onChanged: (v) => picked = v,
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => Navigator.pop(sheet, (value: picked)),
          child: const Text('Usar este valor'),
        ),
        if (current != null) ...[
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => Navigator.pop(sheet, (value: null)),
            child: const Text('Quitar el dato'),
          ),
        ],
      ],
    ),
  );
}
