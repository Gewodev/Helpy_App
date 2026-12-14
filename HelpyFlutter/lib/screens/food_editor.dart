import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/food_result.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';

Future<bool> openFoodEditor(
  BuildContext context,
  DateTime day, {
  FoodResult? food,
  String? initialName,
  Uint8List? photo,
}) async {
  return await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => FoodEditor(
            day: day,
            food: food,
            initialName: initialName,
            photo: photo,
          ),
        ),
      ) ??
      false;
}

class FoodEditor extends StatefulWidget {
  const FoodEditor({
    super.key,
    required this.day,
    this.food,
    this.initialName,
    this.photo,
  });
  final DateTime day;
  final FoodResult? food;
  final String? initialName;
  final Uint8List? photo;

  @override
  State<FoodEditor> createState() => _FoodEditorState();
}

class _FoodEditorState extends State<FoodEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.food?.name ?? widget.initialName,
  );
  late final _portion = TextEditingController(text: _byWeight ? '100' : '1');
  final _calories = TextEditingController();
  final _protein = TextEditingController();
  final _carbs = TextEditingController();
  final _fat = TextEditingController();
  bool _busy = false;

  bool get _byWeight =>
      widget.food?.serving == '100 g' || widget.food?.serving == '100 ml';
  double? _number(String? raw) =>
      double.tryParse((raw ?? '').trim().replaceAll(',', '.'));
  String _fmt(double v) => v == v.roundToDouble() ? '${v.round()}' : '$v';

  @override
  void initState() {
    super.initState();
    _applyPortion();
    _portion.addListener(_applyPortion);
  }

  void _applyPortion() {
    final amount = _number(_portion.text);
    final food = widget.food;
    if (amount == null ||
        !amount.isFinite ||
        amount <= 0 ||
        amount > (_byWeight ? 2000 : 20) ||
        food == null) {
      return;
    }
    final totals = food.forPortion(amount);
    _calories.text = '${totals.calories}';
    _protein.text = '${totals.protein}';
    _carbs.text = '${totals.carbs}';
    _fat.text = '${totals.fat}';
  }

  @override
  void dispose() {
    _portion.removeListener(_applyPortion);
    for (final controller in [
      _name,
      _portion,
      _calories,
      _protein,
      _carbs,
      _fat,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    final provider = context.read<AppProvider>();
    final now = DateTime.now();
    final date = isSameDay(widget.day, now)
        ? now
        : DateTime(widget.day.year, widget.day.month, widget.day.day, 12);
    setState(() => _busy = true);
    try {
      await provider.addFood(
        _name.text.trim(),
        _number(_calories.text)!.round(),
        _number(_protein.text)?.round() ?? 0,
        _number(_carbs.text)?.round() ?? 0,
        _number(_fat.text)?.round() ?? 0,
        at: date,
        photo: widget.photo,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      showToast(
        context,
        'No se pudo guardar el alimento. Inténtalo de nuevo.',
        error: true,
      );
    }
  }

  Widget _field(
    TextEditingController controller,
    String label,
    double max, {
    bool isRequired = false,
    double min = 0,
    Key? key,
  }) => TextFormField(
    key: key,
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(labelText: label),
    validator: (raw) {
      if (!isRequired && (raw?.trim().isEmpty ?? true)) return null;
      final value = _number(raw);
      return value == null || !value.isFinite || value < min || value > max
          ? 'Ingresa un valor entre ${_fmt(min)} y ${_fmt(max)}.'
          : null;
    },
  );

  @override
  Widget build(BuildContext context) {
    final food = widget.food;
    final isEstimate = food?.source?.startsWith('Estimación') ?? false;
    final portionLabel = _byWeight
        ? 'Cantidad (${food!.serving!.split(' ').last})'
        : 'Porciones';
    return Scaffold(
      appBar: AppBar(title: const Text('Registrar alimento')),
      body: SafeArea(
        top: false,
        child: ResponsiveBody(
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 36),
              children: [
                if (widget.photo case final photo?) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      photo,
                      height: 140,
                      fit: BoxFit.cover,
                      semanticLabel: 'Foto del alimento',
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (food != null) ...[
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          food.source ?? 'Datos nutricionales',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isEstimate
                              ? '${food.calories.round()} kcal aproximadas (${food.serving ?? 'porción'}). Es una estimación visual orientativa: revisa la porción y los valores antes de guardar.'
                              : '${food.calories.round()} kcal por ${food.serving ?? 'porción'}. Puedes corregir los valores antes de guardar.',
                          style: const TextStyle(color: inkSoft),
                        ),
                        if (food.details case final details?) ...[
                          const SizedBox(height: 8),
                          Text(details, style: const TextStyle(color: inkSoft)),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del alimento',
                  ),
                  maxLength: 100,
                  validator: (value) => (value?.trim().isEmpty ?? true)
                      ? 'Ingresa un nombre.'
                      : null,
                ),
                if (food != null) ...[
                  _field(
                    _portion,
                    portionLabel,
                    _byWeight ? 2000 : 20,
                    min: .1,
                    isRequired: true,
                  ),
                  const SizedBox(height: 12),
                ],
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Valores de la porción',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                LayoutBuilder(
                  builder: (context, limits) {
                    final grid =
                        limits.maxWidth >= 330 &&
                        MediaQuery.textScalerOf(context).scale(16) < 23;
                    final column = grid
                        ? (limits.maxWidth - 12) / 2
                        : limits.maxWidth;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final field in [
                          _field(
                            _calories,
                            'Energía (kcal)',
                            10000,
                            isRequired: true,
                          ),
                          _field(_protein, 'Proteínas (g)', 2000),
                          _field(_carbs, 'Carbohidratos (g)', 2000),
                          _field(_fat, 'Grasas (g)', 2000),
                        ])
                          SizedBox(width: column, child: field),
                      ],
                    );
                  },
                ),
                if (food == null) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Los macronutrientes son opcionales.',
                    style: TextStyle(color: inkSoft),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _busy ? null : _save,
                  child: Text(_busy ? 'Guardando…' : 'Guardar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
