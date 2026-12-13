import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import 'main_shell.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;
  String name = '';
  double ageVal = 25;
  double weightVal = 70;
  double heightVal = 170;
  String mainGoal = 'Bajar Grasa';
  String activityLevel = 'Ligeramente Activo';

  late PageController _pageController;
  late TextEditingController _nameCtrl;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final authName = context.read<AuthProvider>().userName;
    if (name.isEmpty && authName.isNotEmpty) {
      name = authName;
      _nameCtrl.text = authName;
    }
  }

  String _analysisMessage = 'Calculando Tasa Metabólica Basal (BMR)...';
  bool _isAnalyzingStarted = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _step);
    _nameCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  void _goToStep(int step) {
    setState(() => _step = step);
    _pageController.animateToPage(
      step,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOutCubic,
    );
    if (step == 5 && !_isAnalyzingStarted) _startAnalysisSimulation();
  }

  void _finishOnboarding() {
    context.read<AppProvider>().setProfile(
      name: name,
      age: ageVal,
      weight: weightVal,
      height: heightVal,
      mainGoal: mainGoal,
      activityLevel: activityLevel,
    );
    context.read<AppProvider>().setOnboarded();
    final auth = context.read<AuthProvider>();
    if (auth.userName != name && name.isNotEmpty) {
      auth.updateName(name);
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const MainShell()),
    );
  }

  void _startAnalysisSimulation() {
    _isAnalyzingStarted = true;
    setState(() => _analysisMessage = 'Calculando Tasa Metabólica Basal (BMR)...');
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _analysisMessage = 'Ajustando según factor de actividad...');
    });
    Future.delayed(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _analysisMessage = 'Distribuyendo macronutrientes...');
    });
    Future.delayed(const Duration(milliseconds: 2700), () {
      if (mounted) setState(() => _analysisMessage = 'Generando tu plan personalizado...');
    });
    Future.delayed(const Duration(milliseconds: 3500), () {
      if (mounted) _goToStep(6);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: iosBgLight,
      appBar: _step > 0 && _step < 5
          ? AppBar(
              leading: IconButton(
                icon: const Icon(CupertinoIcons.chevron_back, color: iosBlue),
                onPressed: () => _goToStep(_step - 1),
              ),
              backgroundColor: Colors.transparent,
              elevation: 0,
            )
          : null,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: PageView(
            controller: _pageController,
            physics: const NeverScrollableScrollPhysics(),
            onPageChanged: (page) => setState(() => _step = page),
            children: [
              _stepWelcome(),
              _stepBasicInfo(),
              _stepMainGoal(),
              _stepBodyMetrics(),
              _stepActivityLevel(),
              _stepAnalyzing(),
              _stepResults(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stepWelcome() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Spacer(),
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFF9500), Color(0xFFFF2D55)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF2D55).withValues(alpha: 0.35),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Icon(CupertinoIcons.heart_fill, color: pureWhite, size: 48),
        ),
        const SizedBox(height: 24),
        const Text(
          'Helpy',
          style: TextStyle(
            fontSize: 42,
            fontWeight: FontWeight.w900,
            color: darkText,
            letterSpacing: -1.5,
            height: 1,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Tu ecosistema premium\nde salud y nutrición',
          style: TextStyle(
            color: secondaryDarkText,
            fontSize: 17,
            fontWeight: FontWeight.w500,
            height: 1.3,
          ),
          textAlign: TextAlign.center,
        ),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: () => _goToStep(1),
            style: ElevatedButton.styleFrom(
              backgroundColor: darkText,
              foregroundColor: pureWhite,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.mail, size: 20),
                SizedBox(width: 10),
                Text('Comenzar', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _stepBasicInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        const Text(
          'Tu información',
          style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: darkText, letterSpacing: -0.8),
        ),
        const SizedBox(height: 6),
        const Text(
          'Cuéntanos quién eres para personalizar tu plan.',
          style: TextStyle(color: secondaryDarkText, fontSize: 15, height: 1.3),
        ),
        const SizedBox(height: 28),
        Container(
          decoration: BoxDecoration(
            color: iosCardLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: pureBlack.withValues(alpha: 0.04)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: TextField(
            controller: _nameCtrl,
            onChanged: (v) => setState(() => name = v),
            decoration: const InputDecoration(
              labelText: 'Nombre',
              hintText: 'Tu nombre',
              filled: false,
              border: InputBorder.none,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Container(
          decoration: BoxDecoration(
            color: iosCardLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: pureBlack.withValues(alpha: 0.04)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              const Text(
                'Edad',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: secondaryDarkText),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    '${ageVal.toInt()} años',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: darkText),
                  ),
                  const Spacer(),
                    SizedBox(
                      width: 100,
                      height: 100,
                      child: CupertinoPicker(
                        magnification: 1.1,
                        itemExtent: 32,
                        diameterRatio: 1.2,
                        squeeze: 1,
                        onSelectedItemChanged: (i) => setState(() => ageVal = (15 + i).toDouble()),
                        scrollController: FixedExtentScrollController(initialItem: (ageVal.toInt() - 15).clamp(0, 65)),
                        children: List.generate(66, (i) => Center(
                          child: Text(
                            '${15 + i}',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: darkText),
                          ),
                        )),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton(
            onPressed: name.isNotEmpty ? () => _goToStep(2) : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: darkText,
              disabledBackgroundColor: darkText.withValues(alpha: 0.2),
              foregroundColor: pureWhite,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Continuar', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
          ),
        ),
      ],
    );
  }

  Widget _stepMainGoal() {
    final goals = ['Bajar Grasa', 'Mantener Peso', 'Aumentar Masa Muscular'];
    final goalIcons = [CupertinoIcons.arrow_down_circle_fill, CupertinoIcons.circle_fill, CupertinoIcons.arrow_up_circle_fill];
    final goalDescriptions = {
      'Bajar Grasa': 'Reducir porcentaje de grasa corporal.',
      'Mantener Peso': 'Optimizar composición corporal.',
      'Aumentar Masa Muscular': 'Fomentar síntesis muscular.',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        const Text('Tu objetivo', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: darkText, letterSpacing: -0.8)),
        const SizedBox(height: 6),
        const Text('Selecciona tu meta principal.', style: TextStyle(color: secondaryDarkText, fontSize: 15)),
        const SizedBox(height: 24),
        Expanded(
          child: ListView.builder(
            itemCount: goals.length,
            itemBuilder: (_, i) {
              final g = goals[i];
              final sel = mainGoal == g;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: GestureDetector(
                  onTap: () => setState(() => mainGoal = g),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: iosCardLight,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: sel ? darkText : pureBlack.withValues(alpha: 0.04),
                        width: sel ? 1.5 : 1,
                      ),
                      boxShadow: sel ? [BoxShadow(color: darkText.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 4))] : null,
                    ),
                    child: Row(
                      children: [
                        Icon(goalIcons[i], color: sel ? darkText : mediumGray, size: 24),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(g, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: darkText)),
                              const SizedBox(height: 2),
                              Text(goalDescriptions[g] ?? '', style: const TextStyle(color: secondaryDarkText, fontSize: 13)),
                            ],
                          ),
                        ),
                        Icon(sel ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.circle, color: sel ? darkText : mediumGray.withValues(alpha: 0.4), size: 22),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton(
            onPressed: () => _goToStep(3),
            style: ElevatedButton.styleFrom(
              backgroundColor: darkText, foregroundColor: pureWhite,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Continuar', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
          ),
        ),
      ],
    );
  }

  Widget _stepBodyMetrics() {
    final bmi = weightVal / ((heightVal / 100) * (heightVal / 100));
    final bmiCat = bmi < 18.5 ? 'Bajo Peso' : bmi < 25 ? 'Normal' : bmi < 30 ? 'Sobrepeso' : 'Obesidad';
    final bmiColor = bmi < 18.5 ? iosOrange : bmi < 25 ? iosGreen : bmi < 30 ? iosOrange : iosRed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        const Text('Tus medidas', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: darkText, letterSpacing: -0.8)),
        const SizedBox(height: 6),
        const Text('Ajusta tu peso y altura para ver tu IMC en tiempo real.', style: TextStyle(color: secondaryDarkText, fontSize: 15)),
        const SizedBox(height: 24),

        Expanded(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: iosCardLight,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: pureBlack.withValues(alpha: 0.04)),
                  boxShadow: [BoxShadow(color: pureBlack.withValues(alpha: 0.02), blurRadius: 16, offset: const Offset(0, 4))],
                ),
                child: Column(
                  children: [
                    Row(children: [
                      const Icon(CupertinoIcons.suit_heart, color: secondaryDarkText, size: 18),
                      const SizedBox(width: 8),
                      const Text('Peso', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: darkText)),
                      const Spacer(),
                      Text('${weightVal.toStringAsFixed(1)} kg', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 20, color: darkText)),
                    ]),
                    CupertinoSlider(
                      value: weightVal,
                      min: 30,
                      max: 200,
                      activeColor: darkText,
                      onChanged: (v) => setState(() => weightVal = v.roundToDouble()),
                    ),
                    const Divider(height: 24, color: Color(0xFFE5E5EA)),
                    Row(children: [
                      const Icon(CupertinoIcons.arrow_up_arrow_down, color: secondaryDarkText, size: 18),
                      const SizedBox(width: 8),
                      const Text('Altura', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: darkText)),
                      const Spacer(),
                      Text('${heightVal.toStringAsFixed(0)} cm', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 20, color: darkText)),
                    ]),
                    CupertinoSlider(
                      value: heightVal,
                      min: 100,
                      max: 250,
                      activeColor: darkText,
                      onChanged: (v) => setState(() => heightVal = v.roundToDouble()),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: bmiColor.withValues(alpha: 0.2)),
                  gradient: LinearGradient(
                    colors: [bmiColor.withValues(alpha: 0.06), bmiColor.withValues(alpha: 0.02)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  children: [
                    const Text('ÍNDICE DE MASA CORPORAL', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: secondaryDarkText, letterSpacing: 1)),
                    const SizedBox(height: 8),
                    Text(
                      bmi.toStringAsFixed(1),
                      style: TextStyle(fontSize: 48, fontWeight: FontWeight.w900, color: bmiColor, letterSpacing: -2, height: 1),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      bmiCat,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: bmiColor),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton(
            onPressed: () => _goToStep(4),
            style: ElevatedButton.styleFrom(
              backgroundColor: darkText, foregroundColor: pureWhite,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Continuar', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
          ),
        ),
      ],
    );
  }

  Widget _stepActivityLevel() {
    final levels = ['Sedentario', 'Ligeramente Activo', 'Moderadamente Activo', 'Muy Activo'];
    final levelIcons = [CupertinoIcons.moon_zzz, CupertinoIcons.person, CupertinoIcons.sportscourt_fill, CupertinoIcons.flame_fill];
    final levelDescriptions = {
      'Sedentario': 'Poco o ningún ejercicio.',
      'Ligeramente Activo': 'Ejercicio ligero 1-3 días/sem.',
      'Moderadamente Activo': 'Entrenamiento moderado 3-5 días/sem.',
      'Muy Activo': 'Ejercicio intenso diario.',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        const Text('Actividad', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: darkText, letterSpacing: -0.8)),
        const SizedBox(height: 6),
        const Text('¿Cómo es tu rutina física?', style: TextStyle(color: secondaryDarkText, fontSize: 15)),
        const SizedBox(height: 24),
        Expanded(
          child: ListView.builder(
            itemCount: levels.length,
            itemBuilder: (_, i) {
              final l = levels[i];
              final sel = activityLevel == l;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: GestureDetector(
                  onTap: () => setState(() => activityLevel = l),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: iosCardLight,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: sel ? darkText : pureBlack.withValues(alpha: 0.04),
                        width: sel ? 1.5 : 1,
                      ),
                      boxShadow: sel ? [BoxShadow(color: darkText.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 4))] : null,
                    ),
                    child: Row(
                      children: [
                        Icon(levelIcons[i], color: sel ? darkText : mediumGray, size: 22),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: darkText)),
                              const SizedBox(height: 2),
                              Text(levelDescriptions[l] ?? '', style: const TextStyle(color: secondaryDarkText, fontSize: 13)),
                            ],
                          ),
                        ),
                        Icon(sel ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.circle, color: sel ? darkText : mediumGray.withValues(alpha: 0.4), size: 22),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton(
            onPressed: () => _goToStep(5),
            style: ElevatedButton.styleFrom(
              backgroundColor: darkText, foregroundColor: pureWhite,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Analizar', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
          ),
        ),
      ],
    );
  }

  Widget _stepAnalyzing() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Spacer(),
        Container(
          width: 100, height: 100,
          decoration: BoxDecoration(
            color: darkText.withValues(alpha: 0.04),
            shape: BoxShape.circle,
          ),
          child: const Center(
            child: SizedBox(
              width: 48, height: 48,
              child: CircularProgressIndicator(
                strokeWidth: 4,
                valueColor: AlwaysStoppedAnimation<Color>(darkText),
              ),
            ),
          ),
        ),
        const SizedBox(height: 32),
        Text(_analysisMessage, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: darkText), textAlign: TextAlign.center),
        const SizedBox(height: 8),
        const Text('Construyendo tu plan personalizado...', style: TextStyle(fontSize: 14, color: secondaryDarkText)),
        const Spacer(),
      ],
    );
  }

  Widget _stepResults() {
    final prov = context.read<AppProvider>();
    final tc = prov.targetCalories;
    final p = prov.proteinGoal;
    final c = prov.carbsGoal;
    final f = prov.fatGoal;
    final bmi = prov.bmi;
    final bmiColor = bmi < 18.5 ? iosOrange : bmi < 25 ? iosGreen : bmi < 30 ? iosOrange : iosRed;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          const Text('Tu Plan', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: darkText, letterSpacing: -0.8)),
          const SizedBox(height: 6),
          const Text('Metas diarias personalizadas para ti.', style: TextStyle(color: secondaryDarkText, fontSize: 15)),
          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: iosCardLight,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: pureBlack.withValues(alpha: 0.04)),
              boxShadow: [BoxShadow(color: pureBlack.withValues(alpha: 0.02), blurRadius: 20, offset: const Offset(0, 6))],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('CALORÍAS DIARIAS', style: TextStyle(color: colorCalories, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
                          const SizedBox(height: 4),
                          Text('$tc kcal', style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: darkText, letterSpacing: -1.5, height: 1)),
                        ],
                      ),
                    ),
                    Container(
                      width: 60, height: 60,
                      decoration: BoxDecoration(
                        border: Border.all(color: colorCalories, width: 3),
                        borderRadius: BorderRadius.circular(16),
                        color: colorCalories.withValues(alpha: 0.04),
                      ),
                      child: Center(
                        child: Text(bmi.toStringAsFixed(1), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: bmiColor)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: prov.caloricAdjustment < 0 ? iosRed.withValues(alpha: 0.08) : iosGreen.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    prov.caloricAdjustment < 0
                        ? 'Déficit de ${(-prov.caloricAdjustment).toInt()} kcal · $mainGoal'
                        : prov.caloricAdjustment > 0
                            ? 'Superávit de ${prov.caloricAdjustment.toInt()} kcal · $mainGoal'
                            : 'Mantenimiento',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: prov.caloricAdjustment < 0 ? iosRed : iosGreen),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _macroBadge('${p}g', 'Proteína', macroProtein),
                    _macroBadge('${c}g', 'Carbs', macroCarbs),
                    _macroBadge('${f}g', 'Grasa', macroFat),
                  ],
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 80,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Row(
                      children: [
                        Expanded(flex: p, child: Container(color: macroProtein)),
                        const SizedBox(width: 2),
                        Expanded(flex: c, child: Container(color: macroCarbs)),
                        const SizedBox(width: 2),
                        Expanded(flex: f, child: Container(color: macroFat)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Text('${(p * 4 / tc * 100).round()}%', style: const TextStyle(fontSize: 12, color: secondaryDarkText, fontWeight: FontWeight.w600)),
                    Text('${(c * 4 / tc * 100).round()}%', style: const TextStyle(fontSize: 12, color: secondaryDarkText, fontWeight: FontWeight.w600)),
                    Text('${(f * 9 / tc * 100).round()}%', style: const TextStyle(fontSize: 12, color: secondaryDarkText, fontWeight: FontWeight.w600)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: _finishOnboarding,
              style: ElevatedButton.styleFrom(
                backgroundColor: darkText, foregroundColor: pureWhite,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Comenzar', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _macroBadge(String amount, String label, Color color) {
    return Column(
      children: [
        Container(
          width: 56, height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 3),
          ),
          child: Center(child: Text(amount, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: color))),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 12, color: secondaryDarkText, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
