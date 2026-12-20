import 'package:flutter/foundation.dart';
import 'package:health/health.dart';

enum StepsStatus { unknown, unavailable, notGranted, noData, ok }

class StepsReading {
  final StepsStatus status;
  final int steps;
  final int activeCalories;
  final int waterMl;
  const StepsReading(
    this.status, [
    this.steps = 0,
    this.activeCalories = 0,
    this.waterMl = 0,
  ]);
}

/// Reads today's steps, active burned calories, and hydration from Health Connect
/// (Android: Honor Health, Huawei Health, Samsung Health, Wear OS, Garmin, Xiaomi)
/// or HealthKit (iOS: Apple Watch), and can write logged water back to Health Connect.
/// Never prompts unless [requestPermission] is true.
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
    HealthDataType.WATER,
  ];
  static const _allAccess = [
    HealthDataAccess.READ,
    HealthDataAccess.READ,
    HealthDataAccess.READ_WRITE,
  ];
  static const _energyTypes = [HealthDataType.ACTIVE_ENERGY_BURNED];
  static const _energyAccess = [HealthDataAccess.READ];
  static const _waterTypes = [HealthDataType.WATER];
  static const _waterAccess = [HealthDataAccess.READ];
  static const _waterWriteAccess = [HealthDataAccess.READ_WRITE];

  TargetPlatform get _platform => _platformOverride ?? defaultTargetPlatform;

  bool get _supported =>
      !(kIsWeb || _webOverride) &&
      (_platform == TargetPlatform.android || _platform == TargetPlatform.iOS);

  Future<int> _readActiveCaloriesToday(DateTime start, DateTime now) async {
    try {
      final granted = await _health
          .hasPermissions(_energyTypes, permissions: _energyAccess)
          .timeout(_timeout);
      if (granted == false) return 0;
      final rawPoints = await _health
          .getHealthDataFromTypes(
            types: _energyTypes,
            startTime: start,
            endTime: now,
          )
          .timeout(_timeout);
      final points = _health.removeDuplicates(rawPoints);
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

  Future<int> _readStepsFromRecords(DateTime start, DateTime now) async {
    try {
      final rawPoints = await _health
          .getHealthDataFromTypes(
            types: _stepsTypes,
            startTime: start,
            endTime: now,
          )
          .timeout(_timeout);
      final points = _health.removeDuplicates(rawPoints);
      var total = 0.0;
      for (final point in points) {
        final value = point.value;
        if (value is NumericHealthValue) {
          final count = value.numericValue.toDouble();
          if (count.isFinite && count > 0 && count < 200000) {
            total += count;
          }
        }
      }
      return total.round().clamp(0, 200000);
    } catch (_) {
      return 0;
    }
  }

  Future<int> _readWaterMlToday(DateTime start, DateTime now) async {
    try {
      final granted = await _health
          .hasPermissions(_waterTypes, permissions: _waterAccess)
          .timeout(_timeout);
      if (granted == false) return 0;
      final rawPoints = await _health
          .getHealthDataFromTypes(
            types: _waterTypes,
            startTime: start,
            endTime: now,
          )
          .timeout(_timeout);
      final points = _health.removeDuplicates(rawPoints);
      var totalMl = 0.0;
      for (final point in points) {
        final value = point.value;
        if (value is NumericHealthValue) {
          final raw = value.numericValue.toDouble();
          if (!raw.isFinite || raw <= 0) continue;
          // Health plugin reports WATER in liters (e.g. 0.25 L) or mL depending on unit.
          final ml = point.unit == HealthDataUnit.LITER ? raw * 1000.0 : raw;
          if (ml > 0 && ml <= 10000) totalMl += ml;
        }
      }
      return totalMl.round().clamp(0, 10000);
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
        try {
          final allGranted = await _health
              .hasPermissions(_allTypes, permissions: _allAccess)
              .timeout(_timeout);
          if (allGranted != true) {
            await _health.requestAuthorization(
              _allTypes,
              permissions: _allAccess,
            );
          }
        } catch (_) {}
      }
      if (granted == false || (isAndroid && granted != true)) {
        return const StepsReading(StepsStatus.notGranted);
      }

      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day);
      final steps = await _health
          .getTotalStepsInInterval(start, now)
          .timeout(_timeout);
      var safeSteps = steps ?? 0;
      if (safeSteps <= 0) {
        final fallbackSteps = await _readStepsFromRecords(start, now);
        if (fallbackSteps > safeSteps) safeSteps = fallbackSteps;
      }
      if (isAndroid && steps == null && safeSteps <= 0) {
        return const StepsReading(StepsStatus.unavailable);
      }
      final activeCalories = await _readActiveCaloriesToday(start, now);
      final waterMl = await _readWaterMlToday(start, now);
      if (safeSteps <= 0 && activeCalories <= 0 && waterMl <= 0) {
        return const StepsReading(StepsStatus.noData);
      }
      final effectiveCalories = activeCalories > 0
          ? activeCalories
          : (safeSteps >= 100 ? (safeSteps * 0.04).round() : 0);
      return StepsReading(
        StepsStatus.ok,
        safeSteps,
        effectiveCalories,
        waterMl,
      );
    } catch (_) {
      _configured = null;
      return const StepsReading(StepsStatus.unavailable);
    }
  }

  /// Writes a logged water intake (in milliliters) to Health Connect / HealthKit
  /// when write permission is already granted. Silently returns false otherwise.
  Future<bool> writeWaterMl(int ml, {DateTime? at}) async {
    if (!_supported || ml <= 0 || ml > 5000) return false;
    try {
      final isAndroid = _platform == TargetPlatform.android;
      await (_configured ??= _health.configure().timeout(_timeout));
      if (isAndroid &&
          !await _health.isHealthConnectAvailable().timeout(_timeout)) {
        return false;
      }
      final granted = await _health
          .hasPermissions(_waterTypes, permissions: _waterWriteAccess)
          .timeout(_timeout);
      if (granted != true) return false;
      final now = at ?? DateTime.now();
      return await _health
          .writeHealthData(
            value: ml / 1000.0,
            unit: HealthDataUnit.LITER,
            type: HealthDataType.WATER,
            startTime: now.subtract(const Duration(seconds: 1)),
            endTime: now,
          )
          .timeout(_timeout);
    } catch (_) {
      return false;
    }
  }
}
