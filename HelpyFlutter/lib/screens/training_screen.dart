import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/training_set.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';

const _night = Color(0xFF0E1A17);
const _panel = Color(0xFF182A24);
const _muted = Color(0xFFADC3B8);
const _zone = Color(0xFF314941);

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
      for (final muscle in Muscle.values) muscle: muscleLoad(muscle, sets, now),
    };
    final byGroup = sets.where(
      (set) =>
          set.exercise?.primary == _selected ||
          (set.exercise?.secondary.contains(_selected) ?? false),
    );
    final rotation = _back ? _backZones : _frontZones;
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
                  backgroundColor: brandLime,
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
                      Center(
                        child: SizedBox(
                          width: 180,
                          height: 235,
                          child: LayoutBuilder(
                            builder: (_, box) => GestureDetector(
                              onTapUp: (tap) {
                                final position = Offset(
                                  tap.localPosition.dx / box.maxWidth,
                                  tap.localPosition.dy / box.maxHeight,
                                );
                                for (final zone in rotation.entries) {
                                  if (zone.value.any(
                                    (shape) => _path(shape).contains(position),
                                  )) {
                                    setState(() => _selected = zone.key);
                                    break;
                                  }
                                }
                              },
                              child: CustomPaint(
                                painter: _MusclePainter(
                                  rotation,
                                  _selected,
                                  load,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (final muscle in rotation.keys)
                            _GymChip(
                              label: muscle.label,
                              selected: muscle == _selected,
                              onSelect: () =>
                                  setState(() => _selected = muscle),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _selected.label,
                        style: const TextStyle(
                          color: brandLime,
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
                            style: const TextStyle(color: brandLime),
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
    selectedColor: brandLime,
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

typedef _Shape = List<(double, double)>;
typedef _Zones = Map<Muscle, List<_Shape>>;

List<_Shape> _pair(_Shape left) => [
  left,
  left.map((point) => (1 - point.$1, point.$2)).toList(),
];

final _arms = <Muscle, List<_Shape>>{
  Muscle.shoulders: _pair([
    (.36, .20),
    (.25, .20),
    (.20, .24),
    (.20, .32),
    (.29, .30),
    (.34, .27),
  ]),
  Muscle.forearms: _pair([
    (.19, .43),
    (.24, .46),
    (.18, .60),
    (.11, .58),
    (.12, .51),
  ]),
  Muscle.calves: _pair([
    (.48, .77),
    (.36, .76),
    (.37, .90),
    (.40, .96),
    (.45, .95),
    (.46, .86),
  ]),
};
final _frontZones = <Muscle, List<_Shape>>{
  ..._arms,
  Muscle.chest: _pair([
    (.48, .22),
    (.39, .20),
    (.31, .30),
    (.34, .35),
    (.48, .34),
  ]),
  Muscle.biceps: _pair([
    (.20, .33),
    (.29, .32),
    (.26, .43),
    (.20, .45),
    (.17, .40),
  ]),
  Muscle.core: [
    [
      (.34, .37),
      (.50, .36),
      (.66, .37),
      (.68, .52),
      (.56, .59),
      (.44, .59),
      (.32, .52),
    ],
  ],
  Muscle.quads: _pair([
    (.32, .55),
    (.47, .60),
    (.48, .74),
    (.35, .74),
    (.31, .67),
  ]),
};
final _backZones = <Muscle, List<_Shape>>{
  ..._arms,
  Muscle.upperBack: [
    [(.50, .17), (.64, .20), (.63, .32), (.50, .36), (.37, .32), (.36, .20)],
  ],
  Muscle.lats: _pair([
    (.34, .29),
    (.38, .34),
    (.47, .38),
    (.45, .46),
    (.35, .43),
    (.32, .36),
  ]),
  Muscle.lowerBack: [
    [(.44, .42), (.56, .42), (.62, .51), (.51, .53), (.38, .51)],
  ],
  Muscle.triceps: _pair([
    (.29, .32),
    (.26, .43),
    (.20, .45),
    (.17, .40),
    (.20, .33),
  ]),
  Muscle.glutes: _pair([
    (.38, .49),
    (.49, .53),
    (.48, .61),
    (.40, .64),
    (.31, .61),
    (.32, .54),
  ]),
  Muscle.hamstrings: _pair([
    (.33, .63),
    (.42, .65),
    (.48, .63),
    (.47, .74),
    (.35, .74),
  ]),
};

Path _path(_Shape points) {
  final vertices = points.map((p) => Offset(p.$1, p.$2)).toList();
  final path = Path();
  for (var i = 0; i < vertices.length; i++) {
    final vertex = vertices[i];
    final before = Offset.lerp(
      vertex,
      vertices[(i - 1) % vertices.length],
      .13,
    )!;
    final after = Offset.lerp(
      vertex,
      vertices[(i + 1) % vertices.length],
      .13,
    )!;
    if (i == 0) {
      path.moveTo(before.dx, before.dy);
    } else {
      path.lineTo(before.dx, before.dy);
    }
    path.quadraticBezierTo(vertex.dx, vertex.dy, after.dx, after.dy);
  }
  return path..close();
}

class _MusclePainter extends CustomPainter {
  const _MusclePainter(this.zones, this.selected, this.load);
  final _Zones zones;
  final Muscle selected;
  final Map<Muscle, double> load;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width, size.height);
    canvas.drawOval(
      const Rect.fromLTWH(.42, .045, .16, .13),
      Paint()..color = _zone,
    );
    for (final entry in zones.entries) {
      final amount = ((load[entry.key] ?? 0) / 3).clamp(0.0, 1.0);
      final color = entry.key == selected
          ? brandLime
          : Color.lerp(_zone, const Color(0xFF57B886), amount)!;
      for (final shape in entry.value) {
        canvas.drawPath(_path(shape), Paint()..color = color);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MusclePainter oldDelegate) =>
      oldDelegate.zones != zones ||
      oldDelegate.selected != selected ||
      oldDelegate.load != load;
}
