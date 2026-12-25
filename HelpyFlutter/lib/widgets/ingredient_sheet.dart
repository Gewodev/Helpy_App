import 'package:flutter/material.dart';

import '../models/food_result.dart';
import '../models/portion_draft.dart';
import '../services/food_search_service.dart';
import '../theme/app_colors.dart';
import 'common_widgets.dart';
import 'food_image.dart';
import 'nutrition_widgets.dart';

/// Pide los gramos de un ingrediente y enseña al momento lo que aporta.
Future<double?> showIngredientSheet(
  BuildContext context,
  FoodIngredient item, {
  bool adding = false,
}) => showHelpySheet<double>(
  context,
  title: adding ? 'Añadir ingrediente' : 'Cantidad',
  builder: (_) => _IngredientForm(item: item, adding: adding),
);

class _IngredientForm extends StatefulWidget {
  const _IngredientForm({required this.item, required this.adding});

  final FoodIngredient item;
  final bool adding;

  @override
  State<_IngredientForm> createState() => _IngredientFormState();
}

class _IngredientFormState extends State<_IngredientForm> {
  final _form = GlobalKey<FormState>();
  late final _grams = TextEditingController(
    text: formatAmount(widget.item.grams.roundToDouble()),
  );
  late double _value = widget.item.grams;

  /// Medidas caseras del alimento cuando viene del catálogo.
  late final List<FoodServingUnit> _units = [
    if (FoodSearchService.catalogNow?[widget.item.foodId]?.food case final food?
        when food.portions.isNotEmpty)
      ...resolveCoherentUnits(food).where((unit) => !unit.isWeight),
  ];

  @override
  void dispose() {
    _grams.dispose();
    super.dispose();
  }

  void _save() {
    if (_form.currentState!.validate()) Navigator.pop(context, _value);
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final item = widget.item;
    final selected = _units
        .where((unit) => (unit.grams - _value).abs() < .5)
        .firstOrNull;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              FoodImage.ingredient(item, size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name, style: text.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      '${item.caloriesFor(_value).round()} kcal · '
                      'P ${item.proteinFor(_value).round()} · '
                      'C ${item.carbsFor(_value).round()} · '
                      'G ${item.fatFor(_value).round()}',
                      style: text.bodySmall?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          TextFormField(
            controller: _grams,
            autofocus: true,
            style: text.titleLarge,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(labelText: 'Cantidad (g)'),
            onTap: () => _grams.selection = TextSelection(
              baseOffset: 0,
              extentOffset: _grams.text.length,
            ),
            onChanged: (raw) {
              final value = parseAmount(raw);
              if (value != null && value.isFinite && value > 0) {
                setState(() => _value = value);
              }
            },
            onFieldSubmitted: (_) => _save(),
            validator: (raw) {
              final value = parseAmount(raw);
              return value == null || value < .1 || value > 5000
                  ? 'Ingresa entre 0.1 y 5000 g.'
                  : null;
            },
          ),
          if (_units.isNotEmpty) ...[
            const SizedBox(height: 12),
            UnitPills(
              units: _units,
              selected: selected?.id,
              labelOf: (unit) => '1 ${unit.label.toLowerCase()}',
              onSelected: (unit) => setState(() {
                _value = unit.grams;
                _grams.text = formatAmount(unit.grams);
              }),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _save,
            child: Text(widget.adding ? 'Añadir' : 'Guardar'),
          ),
          if (item.needsConfirmation) ...[
            const SizedBox(height: 10),
            Text(
              'Esta cantidad es una estimación. Al guardarla queda confirmada.',
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(color: c.inkSoft),
            ),
          ],
        ],
      ),
    );
  }
}
