import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../widgets/common_widgets.dart';
import '../theme/app_colors.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback? onNavigateSearch;
  final VoidCallback? onNavigateProfile;

  const HomeScreen({super.key, this.onNavigateSearch, this.onNavigateProfile});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppProvider>().refreshAll();
    });
  }

  String _getWeekdayName(DateTime date) {
    const names = ['Dom', 'Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb'];
    return names[date.weekday % 7];
  }

  String _getDateHeaderString(DateTime selected, DateTime today) {
    if (selected.day == today.day && selected.month == today.month && selected.year == today.year) {
      return 'Hoy, ${selected.day} de ${_getMonthName(selected.month)}';
    }
    final yesterday = today.subtract(const Duration(days: 1));
    if (selected.day == yesterday.day && selected.month == yesterday.month && selected.year == yesterday.year) {
      return 'Ayer, ${selected.day} de ${_getMonthName(selected.month)}';
    }
    return '${_getWeekdayName(selected)}, ${selected.day} de ${_getMonthName(selected.month)}';
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.day == b.day && a.month == b.month && a.year == b.year;
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final dayList = List.generate(7, (index) {
      return today.add(Duration(days: index - 3));
    });

    return Consumer<AppProvider>(builder: (context, provider, _) {
      // Filter food logs for the selected date
      final dayLogs = provider.foodLogs.where((log) {
        final logDate = DateTime.fromMillisecondsSinceEpoch(log.timestamp);
        return _isSameDay(logDate, _selectedDate);
      }).toList();

      final totalCals = dayLogs.fold(0, (sum, log) => sum + log.calories);
      final totalProtein = dayLogs.fold(0, (sum, log) => sum + log.protein);
      final totalCarbs = dayLogs.fold(0, (sum, log) => sum + log.carbs);
      final totalFat = dayLogs.fold(0, (sum, log) => sum + log.fat);
      
      final waterCount = provider.waterGlassesToday;
      final targetCals = provider.targetCalories;

      final double calProgress = totalCals / targetCals;
      final int calRemaining = (targetCals - totalCals).clamp(0, targetCals);

      return Scaffold(
        backgroundColor: iosBgLight,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Profile & Title
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Resumen',
                          style: Theme.of(context).textTheme.headlineLarge,
                        ),
                        Text(
                          _getDateHeaderString(_selectedDate, today),
                          style: const TextStyle(
                            color: secondaryDarkText,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    GestureDetector(
                      onTap: widget.onNavigateProfile,
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: iosBlue.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                          border: Border.all(color: iosBlue.withValues(alpha: 0.2), width: 1.5),
                        ),
                        child: const Icon(CupertinoIcons.person_fill, color: iosBlue, size: 20),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Weekly Cupertino horizontal chips
                SizedBox(
                  height: 72,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: dayList.length,
                    itemBuilder: (context, idx) {
                      final day = dayList[idx];
                      final isSelected = _isSameDay(day, _selectedDate);
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedDate = day;
                          });
                        },
                        child: _dayChip(day, isSelected),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),

                // Apple Fitness Calorie Ring Card
                Container(
                  decoration: BoxDecoration(
                    color: iosCardLight,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: pureBlack.withValues(alpha: 0.04),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: pureBlack.withValues(alpha: 0.02),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'CALORÍAS',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: colorCalories,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  '$totalCals',
                                  style: const TextStyle(
                                    fontSize: 34,
                                    fontWeight: FontWeight.w800,
                                    color: darkText,
                                    letterSpacing: -1,
                                  ),
                                ),
                                Text(
                                  '/ ${targetCals}kcal',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: mediumGray,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              calRemaining > 0 
                                  ? 'Te faltan $calRemaining kcal para tu meta' 
                                  : '¡Meta de calorías alcanzada!',
                              style: const TextStyle(
                                color: secondaryDarkText,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      CupertinoRing(
                        progress: calProgress,
                        size: 84,
                        strokeWidth: 9,
                        color: colorCalories,
                        backgroundColor: colorCalories.withValues(alpha: 0.12),
                        child: const Icon(
                          CupertinoIcons.flame_fill,
                          color: colorCalories,
                          size: 28,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Horizontal list of Macro cards
                SizedBox(
                  height: 128,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    children: [
                      macroMiniCard('Proteínas', '${totalProtein}g', '${provider.proteinGoal}g',
                          totalProtein / provider.proteinGoal, CupertinoIcons.bolt_fill, macroProtein),
                      const SizedBox(width: 12),
                      macroMiniCard('Carbohidratos', '${totalCarbs}g', '${provider.carbsGoal}g',
                          totalCarbs / provider.carbsGoal, CupertinoIcons.square_grid_2x2_fill, macroCarbs),
                      const SizedBox(width: 12),
                      macroMiniCard('Grasas', '${totalFat}g', '${provider.fatGoal}g', 
                          totalFat / provider.fatGoal, CupertinoIcons.drop_fill, macroFat),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Side-by-side Water & Steps Integrated Dashboard
                Row(
                  children: [
                    // Water Card
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: iosCardLight,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: pureBlack.withValues(alpha: 0.04),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: pureBlack.withValues(alpha: 0.01),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: colorWater.withValues(alpha: 0.08),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(CupertinoIcons.drop_fill, color: colorWater, size: 18),
                                ),
                                Row(
                                  children: [
                                    if (waterCount > 0)
                                      GestureDetector(
                                        onTap: () => provider.removeLastWater(),
                                        child: Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: BoxDecoration(
                                            color: colorWater.withValues(alpha: 0.08),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(CupertinoIcons.minus, color: colorWater, size: 14),
                                        ),
                                      ),
                                    const SizedBox(width: 6),
                                    GestureDetector(
                                      onTap: () => provider.addWater(1),
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: colorWater.withValues(alpha: 0.08),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(CupertinoIcons.add, color: colorWater, size: 14),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Agua',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: darkText,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$waterCount / 8 vasos',
                              style: const TextStyle(
                                color: secondaryDarkText,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Steps Card
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: iosCardLight,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: pureBlack.withValues(alpha: 0.04),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: pureBlack.withValues(alpha: 0.01),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: colorSteps.withValues(alpha: 0.08),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(CupertinoIcons.sportscourt_fill, color: colorSteps, size: 18),
                                ),
                                GestureDetector(
                                  onTap: () => provider.syncSteps(),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: colorSteps.withValues(alpha: 0.08),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(CupertinoIcons.refresh, color: colorSteps, size: 14),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Pasos',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: darkText,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${provider.steps} pasos',
                              style: const TextStyle(
                                color: secondaryDarkText,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Daily Food Log Title & Add Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Registro Diario',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: darkText,
                        letterSpacing: -0.5,
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          onPressed: widget.onNavigateSearch,
                          icon: const Icon(CupertinoIcons.add, color: iosBlue),
                          style: IconButton.styleFrom(
                            backgroundColor: iosBlue.withValues(alpha: 0.1),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Food Logs List (Dismissible)
                if (dayLogs.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    alignment: Alignment.center,
                    child: Column(
                      children: [
                        const Icon(CupertinoIcons.square_list, color: mediumGray, size: 36),
                        const SizedBox(height: 8),
                        Text(
                          'No has registrado alimentos hoy.',
                          style: TextStyle(color: Colors.grey[600], fontSize: 15),
                        ),
                      ],
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: dayLogs.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 8),
                    itemBuilder: (context, idx) {
                      final log = dayLogs[idx];
                      return Dismissible(
                        key: Key('food_log_${log.id ?? idx}_${log.timestamp}'),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          decoration: BoxDecoration(
                            color: iosRed,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(CupertinoIcons.trash, color: Colors.white),
                        ),
                        onDismissed: (_) {
                          if (log.id != null) {
                            provider.deleteFood(log.id!);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('"${log.name}" eliminado'),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          }
                        },
                        child: foodItem(
                          log.name,
                          '${log.calories} kcal',
                          '${log.protein}g',
                          '${log.carbs}g',
                          '${log.fat}g',
                          onDelete: () {
                            if (log.id != null) {
                              provider.deleteFood(log.id!);
                            }
                          },
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _dayChip(DateTime date, bool selected) {
    return Container(
      width: 54,
      margin: const EdgeInsets.only(right: 8),
      decoration: BoxDecoration(
        color: selected ? iosBlue : iosCardLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected ? Colors.transparent : pureBlack.withValues(alpha: 0.04),
          width: 1,
        ),
        boxShadow: selected ? [
          BoxShadow(
            color: iosBlue.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          )
        ] : null,
      ),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            _getWeekdayName(date),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : mediumGray,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${date.day}',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: selected ? Colors.white : darkText,
            ),
          ),
        ],
      ),
    );
  }

  String _getMonthName(int month) {
    const months = [
      '', 'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
      'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'
    ];
    return months[month];
  }
}
