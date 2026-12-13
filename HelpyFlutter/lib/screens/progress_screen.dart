import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  String _weightTimeframe = '1M';
  String _calTimeframe = '1M';

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(builder: (context, provider, _) {
      final bmi = provider.bmi;
      final bmiCat = provider.bmiCategory;
      final bmiColor = bmi < 18.5 ? iosOrange : bmi < 25 ? iosGreen : bmi < 30 ? iosOrange : iosRed;

      return Scaffold(
        backgroundColor: iosBgLight,
        body: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Progreso',
                  style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: darkText, letterSpacing: -1),
                ),
                const SizedBox(height: 20),

                // BMI + Weight summary row
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: iosCardLight,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: pureBlack.withValues(alpha: 0.04)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Peso Actual', style: TextStyle(color: secondaryDarkText, fontSize: 13, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            Text('${provider.weight.toStringAsFixed(1)} kg', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: darkText, letterSpacing: -0.5)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: bmiColor.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: bmiColor.withValues(alpha: 0.15)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('IMC', style: TextStyle(color: secondaryDarkText, fontSize: 13, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(bmi.toStringAsFixed(1), style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: bmiColor, letterSpacing: -0.5)),
                                const SizedBox(width: 6),
                                Text(bmiCat, style: TextStyle(fontSize: 12, color: bmiColor, fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Weight Progress Chart
                _weightChartCard(),
                const SizedBox(height: 16),

                // Calorie Average + Bar Chart
                _calorieChartCard(),
                const SizedBox(height: 16),

                // Macro Distribution Pie
                _macroPieCard(provider),
                const SizedBox(height: 16),

                // Water chart
                _waterChartCard(),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _weightChartCard() {
    return Container(
      decoration: BoxDecoration(
        color: iosCardLight,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: pureBlack.withValues(alpha: 0.04)),
        boxShadow: [BoxShadow(color: pureBlack.withValues(alpha: 0.02), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Historial de Peso', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: darkText)),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 180,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  horizontalInterval: 5,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (v) => FlLine(color: pureBlack.withValues(alpha: 0.04), strokeWidth: 1),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 36, getTitlesWidget: (v, _) => Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Text('${v.toInt()}', style: const TextStyle(fontSize: 10, color: mediumGray, fontWeight: FontWeight.w500)),
                  ))),
                  bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 24, interval: 1, getTitlesWidget: (v, _) {
                    const labels = ['Sem 1', 'Sem 2', 'Sem 3', 'Sem 4'];
                    return v.toInt() < labels.length ? Text(labels[v.toInt()], style: const TextStyle(fontSize: 10, color: mediumGray, fontWeight: FontWeight.w500)) : const SizedBox();
                  })),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                minX: 0, maxX: 3,
                minY: 60, maxY: 90,
                lineBarsData: [
                  LineChartBarData(
                    spots: [
                      const FlSpot(0, 85),
                      const FlSpot(1, 82.5),
                      const FlSpot(2, 80.1),
                      const FlSpot(3, 78.3),
                    ],
                    isCurved: true,
                    preventCurveOverShooting: true,
                    color: iosBlue,
                    barWidth: 3.5,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, _, _, _) => FlDotCirclePainter(
                        radius: 4, color: iosBlue, strokeWidth: 2, strokeColor: pureWhite,
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [iosBlue.withValues(alpha: 0.2), iosBlue.withValues(alpha: 0.0)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
              ),
              duration: const Duration(milliseconds: 400),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: ['1S', '1M', '6M', '1A', 'TODOS'].map((t) {
              final sel = _weightTimeframe == t;
              return GestureDetector(
                onTap: () => setState(() => _weightTimeframe = t),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: sel ? iosBlue : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(t, style: TextStyle(color: sel ? pureWhite : mediumGray, fontWeight: sel ? FontWeight.bold : FontWeight.normal, fontSize: 12)),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _calorieChartCard() {
    return Container(
      decoration: BoxDecoration(
        color: iosCardLight,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: pureBlack.withValues(alpha: 0.04)),
        boxShadow: [BoxShadow(color: pureBlack.withValues(alpha: 0.02), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Calorías', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: darkText)),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text('1568', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: darkText, letterSpacing: -0.5)),
                  const SizedBox(width: 4),
                  const Text('kcal prom.', style: TextStyle(fontSize: 12, color: secondaryDarkText, fontWeight: FontWeight.w500)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 160,
            child: BarChart(
              BarChartData(
                gridData: FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 24, getTitlesWidget: (v, _) {
                    const days = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
                    return v.toInt() < days.length ? Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(days[v.toInt()], style: const TextStyle(fontSize: 10, color: mediumGray, fontWeight: FontWeight.w500)),
                    ) : const SizedBox();
                  })),
                ),
                barGroups: [
                  _makeBarGroup(0, 1450, colorCalories),
                  _makeBarGroup(1, 1620, colorCalories),
                  _makeBarGroup(2, 1580, colorCalories),
                  _makeBarGroup(3, 1710, colorCalories),
                  _makeBarGroup(4, 1490, colorCalories),
                  _makeBarGroup(5, 1568, iosBlue),
                  _makeBarGroup(6, 1520, colorCalories),
                ],
              ),
              duration: const Duration(milliseconds: 400),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: ['1S', '1M', '6M', '1A'].map((t) {
              final sel = _calTimeframe == t;
              return GestureDetector(
                onTap: () => setState(() => _calTimeframe = t),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: sel ? iosBlue : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(t, style: TextStyle(color: sel ? pureWhite : mediumGray, fontWeight: sel ? FontWeight.bold : FontWeight.normal, fontSize: 12)),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  BarChartGroupData _makeBarGroup(int x, double y, Color color) {
    return BarChartGroupData(
      x: x,
      barRods: [BarChartRodData(toY: y, color: color, width: 16, borderRadius: const BorderRadius.only(topLeft: Radius.circular(6), topRight: Radius.circular(6)))],
    );
  }

  Widget _macroPieCard(AppProvider provider) {
    final p = provider.proteinGoal;
    final c = provider.carbsGoal;
    final f = provider.fatGoal;
    final total = (p + c + f).toDouble();

    return Container(
      decoration: BoxDecoration(
        color: iosCardLight,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: pureBlack.withValues(alpha: 0.04)),
        boxShadow: [BoxShadow(color: pureBlack.withValues(alpha: 0.02), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Distribución de Macros', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: darkText)),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 180,
            child: Row(
              children: [
                Expanded(
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 40,
                      sections: [
                        PieChartSectionData(value: p / total * 100, color: macroProtein, radius: 50, title: '${(p / total * 100).round()}%', titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: pureWhite)),
                        PieChartSectionData(value: c / total * 100, color: macroCarbs, radius: 50, title: '${(c / total * 100).round()}%', titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: pureWhite)),
                        PieChartSectionData(value: f / total * 100, color: macroFat, radius: 50, title: '${(f / total * 100).round()}%', titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: pureWhite)),
                      ],
                    ),
                    duration: const Duration(milliseconds: 400),
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _legendRow(macroProtein, 'Proteína', '${p}g'),
                    const SizedBox(height: 10),
                    _legendRow(macroCarbs, 'Carbs', '${c}g'),
                    const SizedBox(height: 10),
                    _legendRow(macroFat, 'Grasa', '${f}g'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendRow(Color color, String label, String amount) {
    return Row(
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontSize: 13, color: darkText, fontWeight: FontWeight.w600)),
        const SizedBox(width: 8),
        Text(amount, style: const TextStyle(fontSize: 13, color: secondaryDarkText, fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _waterChartCard() {
    return Container(
      decoration: BoxDecoration(
        color: iosCardLight,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: pureBlack.withValues(alpha: 0.04)),
        boxShadow: [BoxShadow(color: pureBlack.withValues(alpha: 0.02), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Consumo de Agua', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: darkText)),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 100,
            child: BarChart(
              BarChartData(
                gridData: FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 20, getTitlesWidget: (v, _) {
                    const days = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
                    return v.toInt() < days.length ? Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(days[v.toInt()], style: const TextStyle(fontSize: 10, color: mediumGray, fontWeight: FontWeight.w500)),
                    ) : const SizedBox();
                  })),
                ),
                barGroups: [
                  _makeBarGroup(0, 5, colorWater),
                  _makeBarGroup(1, 6, colorWater),
                  _makeBarGroup(2, 4, colorWater),
                  _makeBarGroup(3, 7, colorWater),
                  _makeBarGroup(4, 5, colorWater),
                  _makeBarGroup(5, 6, iosBlue),
                  _makeBarGroup(6, 3, colorWater),
                ],
              ),
              duration: const Duration(milliseconds: 400),
            ),
          ),
        ],
      ),
    );
  }
}
