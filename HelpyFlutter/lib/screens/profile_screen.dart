import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(builder: (context, provider, _) {
      final bmi = provider.bmi;
      final bmiCat = provider.bmiCategory;
      final bmiColor = bmi < 18.5 ? iosOrange : bmi < 25 ? iosGreen : bmi < 30 ? iosOrange : iosRed;
      final name = provider.name.isNotEmpty ? provider.name : 'Usuario';
      final weight = provider.weight;
      final height = provider.height;
      final age = provider.age;
      final goal = provider.mainGoal;

      return Scaffold(
        backgroundColor: iosBgLight,
        body: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Perfil',
                      style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: darkText, letterSpacing: -1),
                    ),
                    GestureDetector(
                      onTap: () {},
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: pureBlack.withValues(alpha: 0.04),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(CupertinoIcons.settings, color: darkText, size: 20),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                Center(
                  child: Column(
                    children: [
                      Container(
                        width: 88, height: 88,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [iosBlue, iosIndigo],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          shape: BoxShape.circle,
                          boxShadow: [BoxShadow(color: iosIndigo.withValues(alpha: 0.15), blurRadius: 12, offset: const Offset(0, 4))],
                        ),
                        child: const Icon(CupertinoIcons.person_fill, size: 48, color: pureWhite),
                      ),
                      const SizedBox(height: 14),
                      Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: darkText, letterSpacing: -0.5)),
                      const SizedBox(height: 2),
                      Text('Miembro desde Junio 2026', style: const TextStyle(fontSize: 13, color: secondaryDarkText, fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // BMI Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: bmiColor.withValues(alpha: 0.2)),
                    gradient: LinearGradient(
                      colors: [bmiColor.withValues(alpha: 0.06), bmiColor.withValues(alpha: 0.02)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('ÍNDICE DE MASA CORPORAL', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: secondaryDarkText, letterSpacing: 1)),
                          const SizedBox(height: 6),
                          Text(bmi.toStringAsFixed(1), style: TextStyle(fontSize: 42, fontWeight: FontWeight.w900, color: bmiColor, letterSpacing: -2, height: 1)),
                          const SizedBox(height: 4),
                          Text(bmiCat, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: bmiColor)),
                        ],
                      ),
                      const Spacer(),
                      Container(
                        width: 80, height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: bmiColor, width: 4),
                        ),
                        child: Center(
                          child: Text(
                            '${provider.targetCalories}',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: bmiColor),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Metrics
                _sectionHeader('Métricas y Plan'),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: iosCardLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: pureBlack.withValues(alpha: 0.04)),
                  ),
                  child: Column(
                    children: [
                      _profileRow('Detalles Personales', '$age años, ${weight.toStringAsFixed(1)} kg, ${height.toStringAsFixed(0)} cm', CupertinoIcons.person_fill, iosGreen),
                      const _ProfileDivider(),
                      _profileRow('Meta Actual', goal, CupertinoIcons.flame_fill, iosOrange),
                      const _ProfileDivider(),
                      _profileRow('Actividad', provider.activityLevel, CupertinoIcons.sportscourt_fill, iosIndigo),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Calorie info
                _sectionHeader('Metas Diarias'),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: iosCardLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: pureBlack.withValues(alpha: 0.04)),
                  ),
                  child: Column(
                    children: [
                      _profileRow('Calorías', '${provider.targetCalories} kcal/día', CupertinoIcons.flame_fill, colorCalories),
                      const _ProfileDivider(),
                      _profileRow('Proteína', '${provider.proteinGoal}g/día', CupertinoIcons.bolt_fill, macroProtein),
                      const _ProfileDivider(),
                      _profileRow('Carbohidratos', '${provider.carbsGoal}g/día', CupertinoIcons.square_grid_2x2_fill, macroCarbs),
                      const _ProfileDivider(),
                      _profileRow('Grasas', '${provider.fatGoal}g/día', CupertinoIcons.drop_fill, macroFat),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Advanced metrics
                _sectionHeader('Avanzado'),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: iosCardLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: pureBlack.withValues(alpha: 0.04)),
                  ),
                  child: Column(
                    children: [
                      _profileRow('TMB (BMR)', '${provider.bmr.round()} kcal', CupertinoIcons.chart_bar_fill, iosTeal),
                      const _ProfileDivider(),
                      _profileRow('Gasto Total (TDEE)', '${provider.tdee.round()} kcal', CupertinoIcons.chart_pie_fill, iosPink),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Integrations
                _sectionHeader('Dispositivos y Conexión'),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: iosCardLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: pureBlack.withValues(alpha: 0.04)),
                  ),
                  child: Column(
                    children: [
                      _profileRow('Sincronización de Pasos', 'Google Fit / HealthKit Conectado', CupertinoIcons.sportscourt_fill, iosIndigo),
                      const _ProfileDivider(),
                      _profileRow('Historial de Báscula', 'Última sincronización ayer', CupertinoIcons.chart_bar_fill, iosTeal),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor: darkText,
                      foregroundColor: pureWhite,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Editar Perfil y Metas', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: secondaryDarkText, letterSpacing: 0.5),
      ),
    );
  }

  Widget _profileRow(String title, String subtitle, IconData icon, Color iconBg) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: pureWhite, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: darkText)),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(fontSize: 13, color: secondaryDarkText, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
          const Icon(CupertinoIcons.chevron_right, color: mediumGray, size: 16),
        ],
      ),
    );
  }
}

class _ProfileDivider extends StatelessWidget {
  const _ProfileDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, thickness: 0.5, indent: 54, endIndent: 16, color: Color(0xFFE5E5EA));
  }
}
