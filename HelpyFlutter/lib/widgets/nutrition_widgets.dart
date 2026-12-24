import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/food_result.dart';
import '../models/portion_draft.dart';
import '../theme/app_colors.dart';
import 'common_widgets.dart';

/// Energía y macros de una cantidad concreta.
class NutritionCard extends StatelessWidget {
  const NutritionCard({
    super.key,
    required this.values,
    this.title = 'Valores de la porción',
    this.note,
  });

  final Nutrition values;
  final String title;

  /// Línea bajo la energía, por ejemplo lo que queda de la meta del día.
  final String? note;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final macros = [
      (label: 'Proteína', grams: values.protein, per: 4, color: c.protein),
      (label: 'Carbos', grams: values.carbs, per: 4, color: c.carbs),
      (label: 'Grasas', grams: values.fat, per: 9, color: c.fat),
    ];
    final energy = macros.fold<double>(0, (sum, m) => sum + m.grams * m.per);
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: text.titleSmall?.copyWith(color: c.inkSoft)),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: CountUp(
              values.calories.round(),
              suffix: ' kcal',
              style: text.displaySmall,
            ),
          ),
          if (note case final line?) ...[
            const SizedBox(height: 2),
            Text(line, style: text.bodyMedium),
          ],
          const SizedBox(height: 16),
          _MacroBar([
            for (final m in macros)
              (
                share: energy <= 0 ? 0 : m.grams * m.per / energy,
                color: m.color,
              ),
          ]),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final m in macros)
                Expanded(
                  child: Semantics(
                    label:
                        '${m.label}: ${m.grams.round()} gramos, '
                        '${energy <= 0 ? 0 : (m.grams * m.per / energy * 100).round()} por ciento de la energía',
                    excludeSemantics: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: m.color,
                                shape: BoxShape.circle,
                              ),
                              child: const SizedBox.square(dimension: 8),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                m.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.labelMedium,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        CountUp(
                          m.grams.round(),
                          suffix: ' g',
                          style: text.titleLarge,
                        ),
                      ],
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

/// Reparto de la energía entre los tres macros.
class _MacroBar extends StatelessWidget {
  const _MacroBar(this.parts);

  final List<({double share, Color color})> parts;

  @override
  Widget build(BuildContext context) {
    final track = HelpyTokens.of(context).tint;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: ColoredBox(
          color: track,
          child: SizedBox(
            height: 8,
            child: LayoutBuilder(
              builder: (context, box) => Row(
                children: [
                  for (final part in parts)
                    AnimatedContainer(
                      duration: HelpyMotion.of(context, HelpyMotion.standard),
                      curve: HelpyMotion.easeOut,
                      width: box.maxWidth * part.share,
                      decoration: BoxDecoration(
                        color: part.color,
                        border: BorderDirectional(
                          end: BorderSide(
                            color: HelpyTokens.of(context).surface,
                            width: part.share > .02 && part.share < 1 ? 2 : 0,
                          ),
                        ),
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

/// Medidas de un alimento en cápsulas: se elige con un toque.
class UnitPills extends StatelessWidget {
  const UnitPills({
    super.key,
    required this.units,
    required this.selected,
    required this.onSelected,
    this.labelOf,
  });

  final List<FoodServingUnit> units;
  final String? selected;
  final ValueChanged<FoodServingUnit> onSelected;
  final String Function(FoodServingUnit unit)? labelOf;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    return Tooltip(
      message: 'Cambiar unidad de medida',
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(
          spacing: 8,
          children: [
            for (final unit in units)
              Semantics(
                button: true,
                selected: unit.id == selected,
                child: TactileTap(
                  child: Material(
                    color: unit.id == selected ? c.accent : c.tint,
                    shape: const StadiumBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onSelected(unit);
                      },
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 40),
                        child: Center(
                          widthFactor: 1,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            child: Text(
                              labelOf?.call(unit) ?? unit.label,
                              style: text.titleSmall?.copyWith(
                                color: unit.id == selected ? c.onAccent : c.ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Número grande entre − y +, con las medidas del alimento debajo.
class QuantityCard extends StatelessWidget {
  const QuantityCard({
    super.key,
    required this.draft,
    required this.controller,
    required this.onTyped,
    required this.onStep,
    required this.onUnit,
  });

  final PortionDraft draft;
  final TextEditingController controller;
  final ValueChanged<String> onTyped;
  final ValueChanged<int> onStep;
  final ValueChanged<FoodServingUnit> onUnit;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final unit = draft.unit;
    final label = unit.isWeight
        ? 'Cantidad (${draft.weightLabel})'
        : pluralUnit(unit.label);
    final each = draft.gramsPerUnit;
    final w = draft.weightLabel;
    final String? weight;
    if (!draft.hasGrams) {
      weight = 'El peso de esta porción no está publicado.';
    } else if (unit.isWeight || each <= 0) {
      weight = null;
    } else {
      final one = '1 ${unit.label.toLowerCase()} = ${each.round()} $w';
      weight = draft.amount == 1
          ? one
          : '$one, en total ${draft.grams.round()} $w';
    }
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleIconButton(
                icon: CupertinoIcons.minus,
                tooltip: 'Reducir cantidad',
                size: 46,
                color: c.tint,
                onPressed: draft.canStepDown ? () => onStep(-1) : null,
              ),
              Expanded(
                child: TextFormField(
                  controller: controller,
                  textAlign: TextAlign.center,
                  style: text.displaySmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
                    LengthLimitingTextInputFormatter(7),
                  ],
                  onTap: () => controller.selection = TextSelection(
                    baseOffset: 0,
                    extentOffset: controller.text.length,
                  ),
                  onChanged: onTyped,
                  validator: (raw) => draft.isValidAmount(parseAmount(raw))
                      ? null
                      : 'Entre ${formatAmount(draft.minAmount)} y '
                            '${formatAmount(draft.maxAmount)}',
                  decoration: InputDecoration(
                    labelText: label,
                    filled: false,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 4),
                    floatingLabelAlignment: FloatingLabelAlignment.center,
                    floatingLabelBehavior: FloatingLabelBehavior.always,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                  ),
                ),
              ),
              CircleIconButton(
                icon: CupertinoIcons.plus,
                tooltip: 'Aumentar cantidad',
                size: 46,
                color: c.tint,
                onPressed: draft.canStepUp ? () => onStep(1) : null,
              ),
            ],
          ),
          if (draft.units.length > 1) ...[
            const SizedBox(height: 14),
            Center(
              child: UnitPills(
                units: draft.units,
                selected: unit.id,
                onSelected: onUnit,
                labelOf: (u) => u.isWeight ? draft.weightLabel : u.label,
              ),
            ),
          ],
          if (weight != null) ...[
            const SizedBox(height: 12),
            Text(
              weight,
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Lee "1.5", "1,5" o "1/2" como cantidad.
double? parseAmount(String? raw) =>
    double.tryParse((raw ?? '').trim().replaceAll(',', '.'));
