import 'package:flutter/foundation.dart';
import 'package:health/health.dart';

enum StepsStatus { unknown, unavailable, notGranted, noData, ok }

class StepsReading {
  final StepsStatus status;
  final int steps;
  final int activeCalories;
  const StepsReading(this.status, [this.steps = 0, this.activeCalories = 0]);
}

/// Reads today's steps and active burned calories from Health Connect
/// (Android: Huawei Health, Samsung Health, Wear OS, Garmin, etc.) or
/// HealthKit (iOS: Apple Watch). Never prompts unless [requestPermission]
/// is true.
class HealthService {
  static final HealthService instance = HealthService._();
  HealthService._()
    : _health = Health(),
      _platformOverride = null,
      _webOverride = false,
      _timeout = const Duration(seconds: 10);

  @visibleForTesting
  HealthService.forTest({
    required Health health,
    TargetPlatform? platform,
    bool isWeb = false,
    Duration timeout = const Duration(seconds: 10),
  }) : this._withDeps(
         health: health,
         platformOverride: platform,
         webOverride: isWeb,
         timeout: timeout,
       );

  HealthService._withDeps({
    required this._health,
    required this._platformOverride,
    required this._webOverride,
    required this._timeout,
  });

  final Health _health;
  final TargetPlatform? _platformOverride;
  final bool _webOverride;
  final Duration _timeout;
  Future<void>? _configured;
  static const _stepsTypes = [HealthDataType.STEPS];
  static const _stepsAccess = [HealthDataAccess.READ];
  static const _allTypes = [
    HealthDataType.STEPS,
    HealthDataType.ACTIVE_ENERGY_BURNED,
  ];
  static const _allAccess = [HealthDataAccess.READ, HealthDataAccess.READ];
  static const _energyTypes = [HealthDataType.ACTIVE_ENERGY_BURNED];
  static const _energyAccess = [HealthDataAccess.READ];

  TargetPlatform get _platform => _platformOverride ?? defaultTargetPlatform;

  bool get _supported =>
      !(kIsWeb || _webOverride) &&
      (_platform == TargetPlatform.android || _platform == TargetPlatform.iOS);

  Future<int> _readActiveCaloriesToday(DateTime start, DateTime now) async {
    try {
      final isAndroid = _platform == TargetPlatform.android;
      final granted = await _health
          .hasPermissions(_energyTypes, permissions: _energyAccess)
          .timeout(_timeout);
      if (granted == false || (isAndroid && granted != true)) {
        return 0;
      }
      final points = await _health
          .getHealthDataFromTypes(
            types: _energyTypes,
            startTime: start,
            endTime: now,
          )
          .timeout(_timeout);
      var total = 0.0;
      for (final point in points) {
        final value = point.value;
        if (value is NumericHealthValue) {
          final kcal = value.numericValue.toDouble();
          if (kcal.isFinite && kcal > 0 && kcal < 15000) {
            total += kcal;
          }
        }
      }
      return total.round().clamp(0, 15000);
    } catch (_) {
      return 0;
    }
  }

  Future<StepsReading> getStepsToday({bool requestPermission = false}) async {
    if (!_supported) return const StepsReading(StepsStatus.unavailable);
    try {
      final isAndroid = _platform == TargetPlatform.android;
      await (_configured ??= _health.configure().timeout(_timeout));
      if (isAndroid &&
          !await _health.isHealthConnectAvailable().timeout(_timeout)) {
        if (requestPermission) await _health.installHealthConnect();
        return const StepsReading(StepsStatus.unavailable);
      }
      var granted = await _health
          .hasPermissions(_stepsTypes, permissions: _stepsAccess)
          .timeout(_timeout);
      if (granted != true && requestPermission) {
        granted = await _health.requestAuthorization(
          _allTypes,
          permissions: _allAccess,
        );
      } else if (requestPermission && isAndroid) {
        // Also upgrade active energy read access if steps was already granted.
        try {
          final energyGranted = await _health
              .hasPermissions(_energyTypes, permissions: _energyAccess)
              .timeout(_timeout);
          if (energyGranted != true) {
            await _health.requestAuthorization(
              _allTypes,
              permissions: _allAccess,
            );
          }
        } catch (_) {}
      }
      // HealthKit does not expose read permission status to the app.
      if (granted == false || (isAndroid && granted != true)) {
        return const StepsReading(StepsStatus.notGranted);
      }

      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day);
      final steps = await _health
          .getTotalStepsInInterval(start, now)
          .timeout(_timeout);
      if (isAndroid && steps == null) {
        return const StepsReading(StepsStatus.unavailable);
      }
      final activeCalories = await _readActiveCaloriesToday(start, now);
      final safeSteps = steps ?? 0;
      if (safeSteps <= 0 && activeCalories <= 0) {
        return const StepsReading(StepsStatus.noData);
      }
      return StepsReading(StepsStatus.ok, safeSteps, activeCalories);
    } catch (_) {
      _configured = null;
      return const StepsReading(StepsStatus.unavailable);
    }
  }
}
