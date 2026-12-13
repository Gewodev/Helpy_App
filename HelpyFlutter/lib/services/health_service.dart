import 'package:flutter/foundation.dart';
import 'package:health/health.dart';

enum StepsStatus { unknown, unavailable, notGranted, ok }

class StepsReading {
  final StepsStatus status;
  final int steps;
  const StepsReading(this.status, [this.steps = 0]);
}

/// Reads today's steps from Health Connect (Android) / HealthKit (iOS).
/// Never prompts for permission unless [requestPermission] is true, so the
/// app does not show a system dialog on every launch.
class HealthService {
  static final HealthService instance = HealthService._();
  HealthService._();

  final Health _health = Health();
  Future<void>? _configured;
  static const _types = [HealthDataType.STEPS];
  static const _access = [HealthDataAccess.READ];

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<StepsReading> getStepsToday({bool requestPermission = false}) async {
    if (!_supported) return const StepsReading(StepsStatus.unavailable);
    try {
      await (_configured ??= _health.configure());
      if (defaultTargetPlatform == TargetPlatform.android &&
          !await _health.isHealthConnectAvailable()) {
        if (requestPermission) await _health.installHealthConnect();
        return const StepsReading(StepsStatus.unavailable);
      }
      var granted =
          await _health.hasPermissions(_types, permissions: _access) ?? false;
      if (!granted && requestPermission) {
        granted = await _health.requestAuthorization(
          _types,
          permissions: _access,
        );
      }
      if (!granted) return const StepsReading(StepsStatus.notGranted);

      final now = DateTime.now();
      final steps = await _health.getTotalStepsInInterval(
        DateTime(now.year, now.month, now.day),
        now,
      );
      return StepsReading(StepsStatus.ok, steps ?? 0);
    } catch (e) {
      debugPrint('HealthService: $e');
      return const StepsReading(StepsStatus.unavailable);
    }
  }
}
