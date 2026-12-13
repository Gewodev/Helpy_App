import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/training_set.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import '../widgets/muscle_map.dart';

const _night = Color(0xFF101010);
const _panel = Color(0xFF1A1A1A);
const _muted = Color(0xFFBDBDBD);
const _zone = Color(0xFF333333);

class TrainingScreen extends StatefulWidget {
  const TrainingScreen({super.key});
  @override
  State<TrainingScreen> createState() => _TrainingScreenState();
}

class _TrainingScreenState extends State<TrainingScreen> {
  Muscle _selected = Muscle.chest;
  bool _back = false;

  @override
  Widget build(BuildContext context) {
    final sets = context.watch<AppProvider>().training;
    final now = DateTime.now();
    final load = {
      for (final muscle in Muscle.values)
        muscle: muscleLoad(
          muscle,
          sets,
          now,
          also: muscle == Muscle.upperBack ? Muscle.lats : null,
        ),
    };
    final selectedGroup = {
      _selected,
      if (_selected == Muscle.upperBack) Muscle.lats,
    };
    final byGroup = sets.where(
      (set) =>
          selectedGroup.contains(set.exercise?.primary) ||
          (set.exercise?.secondary.any(selectedGroup.contains) ?? false),
    );
    final text = Theme.of(context).textTheme;
    return ColoredBox(
      color: _night,
      child: SafeArea(
        child: ResponsiveBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 32),
            children: [
              Text(
                'Entrenamiento',
                style: text.headlineLarge?.copyWith(color: surface),
              ),
              const SizedBox(height: 4),
              const Text(
                'Registra series y consulta los músculos que has trabajado.',
                style: TextStyle(color: _muted),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: surface,
                  foregroundColor: _night,
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => _TrainingEditor(initial: _selected),
                  ),
                ),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Registrar serie'),
              ),
              const SizedBox(height: 18),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: _panel,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mapa muscular',
                        style: text.titleMedium?.copyWith(color: surface),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final back in [false, true])
                            _GymChip(
                              label: back ? 'Posterior' : 'Anterior',
                              selected: back == _back,
                              onSelect: () => setState(() {
                                _back = back;
                                _selected = back
                                    ? Muscle.upperBack
                                    : Muscle.chest;
                              }),
                            ),
                        ],
                      ),
                      FutureBuilder<AnatomyAtlas>(
                        future: AnatomyAtlas.load(),
                        builder: (context, snapshot) {
                          final atlas = snapshot.data;
                          if (atlas == null) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 24),
                              child: Text(
                                snapshot.hasError
                                    ? 'No se pudo abrir el mapa muscular.'
                                    : 'Cargando mapa muscular…',
                                style: const TextStyle(color: _muted),
                              ),
                            );
                          }
                          final view = _back ? atlas.back : atlas.front;
                          final groups = view.muscles;
                          return Column(
                            children: [
                              SizedBox(
                                height: 306,
                                child: Center(
                                  child: AspectRatio(
                                    aspectRatio: .5,
                                    child: MuscleMap(
                                      view: view,
                                      selected: _selected,
                                      loads: load,
                                      onSelected: (muscle) =>
                                          setState(() => _selected = muscle),
                                    ),
                                  ),
                                ),
                              ),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  spacing: 6,
                                  children: [
                                    for (final muscle in [
                                      if (_back) Muscle.upperBack,
                                      ...Muscle.values.where(
                                        (m) => m != Muscle.upperBack,
                                      ),
                                    ])
                                      if (groups.contains(muscle))
                                        _GymChip(
                                          label: muscle.label,
                                          selected: muscle == _selected,
                                          onSelect: () => setState(
                                            () => _selected = muscle,
                                          ),
                                        ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _selected.label,
                        style: const TextStyle(
                          color: surface,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        byGroup.isEmpty
                            ? 'Aún no hay series registradas para esta zona.'
                            : '${byGroup.length} ${byGroup.length == 1 ? 'serie' : 'series'} · carga reciente ${load[_selected]!.toStringAsFixed(1)}',
                        style: const TextStyle(color: _muted),
                      ),
                      if (byGroup.isNotEmpty)
                        const Text(
                          'La carga se estima a partir de las series y el tiempo transcurrido.',
                          style: TextStyle(color: _muted),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Series recientes',
                style: text.headlineSmall?.copyWith(color: surface),
              ),
              const SizedBox(height: 8),
              if (sets.isEmpty)
                const Text(
                  'Las series que registres aparecerán aquí.',
                  style: TextStyle(color: _muted),
                ),
              for (final set in sets.take(12))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    tileColor: _panel,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    title: Text(
                      set.exercise?.name ?? 'Ejercicio',
                      style: const TextStyle(color: surface),
                    ),
                    subtitle: Text(
                      '${set.reps} rep. · ${set.load.toStringAsFixed(1)} kg · ${set.date.day}/${set.date.month}',
                      style: const TextStyle(color: _muted),
                    ),
                    trailing: set.oneRepMax == null
                        ? null
                        : Text(
                            '${set.oneRepMax!.round()} kg 1RM',
                            style: const TextStyle(color: surface),
                          ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GymChip extends StatelessWidget {
  const _GymChip({
    required this.label,
    required this.selected,
    required this.onSelect,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Text(label),
    selected: selected,
    onSelected: (_) => onSelect(),
    backgroundColor: _zone,
    selectedColor: surface,
    surfaceTintColor: Colors.transparent,
    side: BorderSide.none,
    checkmarkColor: _night,
    labelStyle: TextStyle(color: selected ? _night : surface),
  );
}

class _TrainingEditor extends StatefulWidget {
  const _TrainingEditor({required this.initial});
  final Muscle initial;
  @override
  State<_TrainingEditor> createState() => _TrainingEditorState();
}

class _TrainingEditorState extends State<_TrainingEditor> {
  final _form = GlobalKey<FormState>();
  final _load = TextEditingController();
  final _reps = TextEditingController();
  late Exercise _exercise =
      exercises.where((e) => e.primary == widget.initial).firstOrNull ??
      exercises.first;
  bool _busy = false;

  @override
  void dispose() {
    _load.dispose();
    _reps.dispose();
    super.dispose();
  }

  double? get _kg => double.tryParse(_load.text.trim().replaceAll(',', '.'));
  int? get _count => int.tryParse(_reps.text.trim());

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    final provider = context.read<AppProvider>();
    setState(() => _busy = true);
    try {
      await provider.addTrainingSet(
        TrainingSet(
          exerciseId: _exercise.id,
          load: _kg!,
          reps: _count!,
          date: DateTime.now(),
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        showToast(context, 'No se pudo guardar la serie.', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final estimate = estimateOneRepMax(_kg ?? 0, _count ?? 0);
    return Scaffold(
      appBar: AppBar(title: const Text('Registrar serie')),
      body: SafeArea(
        top: false,
        child: ResponsiveBody(
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(22),
              children: [
                DropdownButtonFormField<Exercise>(
                  initialValue: _exercise,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Ejercicio'),
                  items: exercises
                      .map(
                        (e) => DropdownMenuItem(value: e, child: Text(e.name)),
                      )
                      .toList(),
                  onChanged: (exercise) =>
                      setState(() => _exercise = exercise!),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _load,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Carga (kg)',
                    helperText: 'Usa 0 si no añadiste peso.',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (_) {
                    final value = _kg;
                    return value == null ||
                            !value.isFinite ||
                            value < 0 ||
                            value > 1000
                        ? 'Ingresa de 0 a 1000 kg.'
                        : null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _reps,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'Repeticiones'),
                  keyboardType: TextInputType.number,
                  validator: (_) =>
                      _count == null || _count! < 1 || _count! > 100
                      ? 'Ingresa de 1 a 100 repeticiones.'
                      : null,
                ),
                if (estimate != null) ...[
                  const SizedBox(height: 14),
                  Text('1RM estimada · ${estimate.toStringAsFixed(1)} kg'),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _busy ? null : _save,
                  child: Text(_busy ? 'Guardando…' : 'Guardar serie'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
