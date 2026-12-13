import 'package:health/health.dart';

class HealthService {
  static final HealthService instance = HealthService._();
  HealthService._();

  Future<int> getStepsToday() async {
    final health = Health();

    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);

    try {
      final requested = await health.requestAuthorization([HealthDataType.STEPS]);
      if (!requested) return 0;

      final data = await health.getHealthDataFromTypes(
        types: [HealthDataType.STEPS],
        startTime: startOfDay,
        endTime: now,
      );
      if (data.isNotEmpty) {
        final total = data.fold<int>(0, (sum, point) => sum + (point.value as int? ?? 0));
        return total;
      }
    } catch (e) {
      // Silently fail
    }
    return 0;
  }
}
