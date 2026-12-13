import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/user_profile.dart';
import '../providers/app_provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/common_widgets.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.editing = false});

  final bool editing;
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _goals = [
    'Mantener Peso',
    'Bajar Grasa',
    'Aumentar Masa Muscular',
  ];
  static const _activities = [
    'Sedentario',
    'Ligeramente Activo',
    'Moderadamente Activo',
    'Muy Activo',
    'Extremadamente Activo',
  ];
  final _form = GlobalKey<FormState>();
  final _age = TextEditingController();
  final _weight = TextEditingController();
  final _height = TextEditingController();
  String? _sex;
  String _goal = _goals.first;
  String _activity = _activities[1];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (!widget.editing) return;
    final profile = context.read<AppProvider>().profile;
    _age.text = profile.age.toStringAsFixed(0);
    _weight.text = profile.weight.toString();
    _height.text = profile.height.toString();
    _sex = profile.sex;
    if (_goals.contains(profile.mainGoal)) _goal = profile.mainGoal;
    if (_activities.contains(profile.activityLevel)) {
      _activity = profile.activityLevel;
    }
  }

  @override
  void dispose() {
    _age.dispose();
    _weight.dispose();
    _height.dispose();
    super.dispose();
  }

  double? _parse(String? value) =>
      double.tryParse((value ?? '').trim().replaceAll(',', '.'));

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    final provider = context.read<AppProvider>();
    final data = UserProfile(
      age: _parse(_age.text)!,
      weight: _parse(_weight.text)!,
      height: _parse(_height.text)!,
      sex: _sex!,
      mainGoal: _goal,
      activityLevel: _activity,
    );
    setState(() => _busy = true);
    try {
      await provider.saveProfile(data);
      if (mounted && widget.editing) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        showToast(
          context,
          'No se pudo guardar el perfil. Inténtalo de nuevo.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _number(
    TextEditingController controller,
    String label,
    int min,
    int max, {
    bool decimal = true,
  }) => TextFormField(
    controller: controller,
    keyboardType: TextInputType.numberWithOptions(decimal: decimal),
    decoration: InputDecoration(labelText: label),
    validator: (value) {
      final number = _parse(value);
      return number == null ||
              !number.isFinite ||
              number < min ||
              number > max ||
              (!decimal && number != number.round())
          ? 'Ingresa un valor válido entre $min y $max.'
          : null;
    },
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: widget.editing ? AppBar(title: const Text('Editar perfil')) : null,
    body: SafeArea(
      top: !widget.editing,
      child: ResponsiveBody(
        child: Form(
          key: _form,
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 32),
            children: [
              if (!widget.editing) ...[
                const Align(
                  alignment: Alignment.centerLeft,
                  child: LogoMark(size: 48),
                ),
                const SizedBox(height: 22),
              ],
              const PageTitle(
                'Tu meta diaria',
                subtitle:
                    'Estimamos la energía y los macronutrientes a partir de estos datos.',
              ),
              const SizedBox(height: 22),
              _number(_age, 'Edad (años)', 18, 120, decimal: false),
              const SizedBox(height: 12),
              _number(_weight, 'Peso (kg)', 25, 350),
              const SizedBox(height: 12),
              _number(_height, 'Altura (cm)', 100, 250),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _sex,
                decoration: const InputDecoration(
                  labelText: 'Sexo para la fórmula',
                ),
                items: const [
                  DropdownMenuItem(value: 'F', child: Text('Femenino')),
                  DropdownMenuItem(value: 'M', child: Text('Masculino')),
                ],
                onChanged: (value) => _sex = value,
                validator: (value) =>
                    value == null ? 'Selecciona una opción.' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _goal,
                decoration: const InputDecoration(labelText: 'Objetivo'),
                items: _goals
                    .map(
                      (value) =>
                          DropdownMenuItem(value: value, child: Text(value)),
                    )
                    .toList(),
                onChanged: (value) => _goal = value ?? _goal,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _activity,
                decoration: const InputDecoration(
                  labelText: 'Nivel de actividad',
                ),
                items: _activities
                    .map(
                      (value) =>
                          DropdownMenuItem(value: value, child: Text(value)),
                    )
                    .toList(),
                onChanged: (value) => _activity = value ?? _activity,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: Text(_busy ? 'Guardando…' : 'Guardar perfil'),
              ),
              if (!widget.editing)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () async {
                          try {
                            await context.read<AuthProvider>().logout();
                          } catch (_) {
                            if (context.mounted) {
                              showToast(
                                context,
                                'No se pudo cerrar la sesión.',
                                error: true,
                              );
                            }
                          }
                        },
                  child: const Text('Volver a inicio'),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
