import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:health/health.dart';

enum StepsStatus { unknown, unavailable, notGranted, noData, ok }

class StepsReading {
  final StepsStatus status;
  final int steps;
  final int activeCalories;
  final int waterMl;
  final int distanceMeters;
  final bool waterConnected;
  double get distanceKm => distanceMeters / 1000.0;
  const StepsReading(
    this.status, [
    this.steps = 0,
    this.activeCalories = 0,
    this.waterMl = 0,
    this.distanceMeters = 0,
    this.waterConnected = false,
  ]);
}

class HealthDiagnostics {
  const HealthDiagnostics({
    required this.supported,
    required this.sdkAvailable,
    required this.stepsGranted,
    required this.caloriesGranted,
    required this.waterGranted,
    this.sources = const [],
    this.vendorApps = const [],
    this.lastSync,
  });

  final bool supported;
  final bool sdkAvailable;
  final bool stepsGranted;
  final bool caloriesGranted;
  final bool waterGranted;
  final List<String> sources;
  final List<String> vendorApps;
  final DateTime? lastSync;
}

/// Reads today's steps, active/total burned calories, workout energy and hydration
/// from Health Connect (Android: Honor Health, Huawei Health, Samsung Health,
/// Wear OS, Garmin, Xiaomi) or HealthKit (iOS: Apple Watch), and writes logged water
/// and workouts back when authorized.
/// Evaluates permissions per metric so partial grants still sync available data.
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

  static const _settingsChannel = MethodChannel('helpy/health_connect');

  final Health _health;
  final TargetPlatform? _platformOverride;
  final bool _webOverride;
  final Duration _timeout;
  Future<void>? _configured;
  DateTime? _lastSync;
  List<String> _lastSources = const [];

  static const _stepsTypes = [HealthDataType.STEPS];
  static const _stepsAccess = [HealthDataAccess.READ];
  static const _energyTypes = [HealthDataType.ACTIVE_ENERGY_BURNED];
  static const _energyAccess = [HealthDataAccess.READ];
  static const _totalEnergyTypes = [HealthDataType.TOTAL_CALORIES_BURNED];
  static const _totalEnergyAccess = [HealthDataAccess.READ];
  static const _workoutTypes = [HealthDataType.WORKOUT];
  static const _workoutAccess = [HealthDataAccess.READ];
  static const _waterTypes = [HealthDataType.WATER];
  static const _waterAccess = [HealthDataAccess.READ];
  static const _waterWriteAccess = [HealthDataAccess.READ_WRITE];
  List<HealthDataType> get _distanceTypes => [
    _platform == TargetPlatform.iOS
        ? HealthDataType.DISTANCE_WALKING_RUNNING
        : HealthDataType.DISTANCE_DELTA,
  ];
  List<HealthDataType> get _allTypes => [
    HealthDataType.STEPS,
    HealthDataType.ACTIVE_ENERGY_BURNED,
    HealthDataType.TOTAL_CALORIES_BURNED,
    HealthDataType.WORKOUT,
    HealthDataType.WATER,
    ..._distanceTypes,
  ];

  TargetPlatform get _platform => _platformOverride ?? defaultTargetPlatform;

  bool get _supported =>
      !(kIsWeb || _webOverride) &&
      (_platform == TargetPlatform.android || _platform == TargetPlatform.iOS);

  /// Opens Health Connect settings directly on Android (or Play Store fallback).
  Future<bool> openHealthConnectSettings() async {
    if (kIsWeb || _webOverride || _platform != TargetPlatform.android) {
      return false;
    }
    try {
      final ok = await _settingsChannel.invokeMethod<bool>(
        'openHealthConnectSettings',
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens Helpy's specific permission screen inside Health Connect on Android 14+.
  Future<bool> openHealthConnectPermissions() async {
    if (kIsWeb || _webOverride || _platform != TargetPlatform.android) {
      return false;
    }
    try {
      final ok = await _settingsChannel.invokeMethod<bool>(
        'openHealthConnectPermissions',
      );
      return ok ?? false;
    } catch (_) {
      return openHealthConnectSettings();
    }
  }

  Future<bool> openVendorHealthApp() async {
    if (kIsWeb || _webOverride || _platform != TargetPlatform.android) {
      return false;
    }
    try {
      final ok = await _settingsChannel.invokeMethod<bool>(
        'openVendorHealthApp',
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<List<String>> _getInstalledVendorHealthApps() async {
    if (kIsWeb || _webOverride || _platform != TargetPlatform.android) {
      return const [];
    }
    try {
      final res = await _settingsChannel.invokeListMethod<String>(
        'getInstalledVendorHealthApps',
      );
      return res ?? const [];
    } catch (_) {
      return const [];
    }
  }

  Future<bool> _hasPerm(
    List<HealthDataType> types,
    List<HealthDataAccess> access,
  ) async {
    try {
      final res = await _health
          .hasPermissions(types, permissions: access)
          .timeout(_timeout);
      // On iOS, HealthKit returns null for read permissions by design (privacy);
      // treat non-false as eligible to query so real Apple Health reads succeed.
      return _platform == TargetPlatform.iOS ? res != false : res == true;
    } catch (_) {
      return false;
    }
  }

  void _recordSource(HealthDataPoint point) {
    final name = point.sourceName.trim();
    if (name.isEmpty) return;
    if (!_lastSources.contains(name)) {
      _lastSources = [..._lastSources, name];
    }
  }

  Future<int> _readNumericTotal(
    List<HealthDataType> types,
    DateTime start,
    DateTime now, {
    required double maxTotal,
    bool isWater = false,
  }) async {
    try {
      final rawPoints = await _health
          .getHealthDataFromTypes(types: types, startTime: start, endTime: now)
          .timeout(_timeout);
      final points = _health.removeDuplicates(rawPoints);
      final tomorrowStart = DateTime(start.year, start.month, start.day + 1);
      var total = 0.0;
      for (final point in points) {
        final localEnd = point.dateTo.toLocal();
        if (localEnd.isBefore(start) || !localEnd.isBefore(tomorrowStart)) {
          continue;
        }
        _recordSource(point);
        final value = point.value;
        if (value is NumericHealthValue) {
          final raw = value.numericValue.toDouble();
          if (!raw.isFinite || raw <= 0) continue;
          final scaled = isWater
              ? (point.unit == HealthDataUnit.LITER ? raw * 1000.0 : raw)
              : raw;
          if (scaled > 0 && scaled <= maxTotal) {
            total += scaled;
          }
        } else if (value is WorkoutHealthValue && !isWater) {
          final burned = value.totalEnergyBurned?.toDouble() ?? 0.0;
          if (burned.isFinite && burned > 0 && burned <= maxTotal) {
            total += burned;
          }
        }
      }
      return total.round().clamp(0, maxTotal.round());
    } catch (_) {
      return 0;
    }
  }

  Future<HealthDiagnostics> getDiagnostics() async {
    if (!_supported) {
      return const HealthDiagnostics(
        supported: false,
        sdkAvailable: false,
        stepsGranted: false,
        caloriesGranted: false,
        waterGranted: false,
      );
    }
    try {
      final isAndroid = _platform == TargetPlatform.android;
      await (_configured ??= _health.configure().timeout(_timeout));
      final available =
          !isAndroid ||
          await _health.isHealthConnectAvailable().timeout(_timeout);
      if (!available) {
        return const HealthDiagnostics(
          supported: true,
          sdkAvailable: false,
          stepsGranted: false,
          caloriesGranted: false,
          waterGranted: false,
        );
      }
      final steps = await _hasPerm(_stepsTypes, _stepsAccess);
      final energy =
          await _hasPerm(_energyTypes, _energyAccess) ||
          await _hasPerm(_totalEnergyTypes, _totalEnergyAccess);
      final water = await _hasPerm(_waterTypes, _waterAccess);
      final vendorApps = await _getInstalledVendorHealthApps();
      return HealthDiagnostics(
        supported: true,
        sdkAvailable: true,
        stepsGranted: steps,
        caloriesGranted: energy,
        waterGranted: water,
        sources: List<String>.unmodifiable(_lastSources),
        vendorApps: vendorApps,
        lastSync: _lastSync,
      );
    } catch (_) {
      return const HealthDiagnostics(
        supported: true,
        sdkAvailable: false,
        stepsGranted: false,
        caloriesGranted: false,
        waterGranted: false,
      );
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

      var stepsGranted = await _hasPerm(_stepsTypes, _stepsAccess);
      var energyGranted = await _hasPerm(_energyTypes, _energyAccess);
      var totalEnergyGranted = await _hasPerm(
        _totalEnergyTypes,
        _totalEnergyAccess,
      );
      var workoutGranted = await _hasPerm(_workoutTypes, _workoutAccess);
      var waterGranted = await _hasPerm(_waterTypes, _waterAccess);

      if (requestPermission &&
          (!stepsGranted || !energyGranted || !waterGranted)) {
        // Always request read-only permissions FIRST so Honor/Xiaomi/Android 14
        // Health Connect ROMs don't reject the whole dialog on a write scope.
        try {
          await _health.requestAuthorization(
            _allTypes,
            permissions: const [
              HealthDataAccess.READ,
              HealthDataAccess.READ,
              HealthDataAccess.READ,
              HealthDataAccess.READ,
              HealthDataAccess.READ,
              HealthDataAccess.READ,
            ],
          );
        } on TimeoutException {
          rethrow;
        } catch (_) {
          // Fallback: minimal core read pair.
          try {
            await _health.requestAuthorization(
              const [HealthDataType.STEPS, HealthDataType.ACTIVE_ENERGY_BURNED],
              permissions: const [HealthDataAccess.READ, HealthDataAccess.READ],
            );
          } on TimeoutException {
            rethrow;
          } catch (_) {}
        }
        // Optional non-blocking write permission request for hydration.
        try {
          await _health.requestAuthorization(
            _waterTypes,
            permissions: _waterWriteAccess,
          );
        } catch (_) {}
        // Re-check every metric individually — never drop partial grants!
        stepsGranted = await _hasPerm(_stepsTypes, _stepsAccess);
        energyGranted = await _hasPerm(_energyTypes, _energyAccess);
        totalEnergyGranted = await _hasPerm(
          _totalEnergyTypes,
          _totalEnergyAccess,
        );
        workoutGranted = await _hasPerm(_workoutTypes, _workoutAccess);
        waterGranted = await _hasPerm(_waterTypes, _waterAccess);
      }

      final anyReportedGranted =
          stepsGranted ||
          energyGranted ||
          totalEnergyGranted ||
          workoutGranted ||
          waterGranted;

      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day);
      _lastSources = const [];
      var readSucceededWithoutPermError = false;
      var hitPermissionError = false;

      bool isPermissionFailure(Object err) {
        final msg = err.toString().toLowerCase();
        return msg.contains('securityexception') ||
            msg.contains('permission') ||
            msg.contains('not authorized') ||
            msg.contains('unauthorized');
      }

      // Always read BOTH aggregated total AND deduplicated raw points filtered
      // strictly to the local day [start, tomorrowStart), taking the max so
      // recent steps from vendor apps (Honor/Samsung/Wear OS) aren't delayed.
      final tomorrowStart = DateTime(start.year, start.month, start.day + 1);
      var safeSteps = 0;
      var aggSteps = 0;
      try {
        final agg = await _health
            .getTotalStepsInInterval(start, now)
            .timeout(_timeout);
        if (agg != null && agg >= 0) {
          readSucceededWithoutPermError = true;
          aggSteps = agg;
        }
      } on TimeoutException {
        rethrow;
      } catch (e) {
        if (isPermissionFailure(e)) hitPermissionError = true;
      }
      var rawSumSteps = 0;
      try {
        final rawStepPoints = await _health
            .getHealthDataFromTypes(
              types: _stepsTypes,
              startTime: start,
              endTime: now,
            )
            .timeout(_timeout);
        readSucceededWithoutPermError = true;
        final deduped = _health.removeDuplicates(rawStepPoints);
        var sum = 0.0;
        for (final point in deduped) {
          final localEnd = point.dateTo.toLocal();
          if (localEnd.isBefore(start) || !localEnd.isBefore(tomorrowStart)) {
            continue;
          }
          _recordSource(point);
          final val = point.value;
          if (val is NumericHealthValue) {
            final raw = val.numericValue.toDouble();
            if (raw.isFinite && raw > 0 && raw <= 200000) sum += raw;
          }
        }
        rawSumSteps = sum.round();
      } on TimeoutException {
        rethrow;
      } catch (e) {
        if (isPermissionFailure(e)) hitPermissionError = true;
      }
      safeSteps = aggSteps >= rawSumSteps ? aggSteps : rawSumSteps;

      var activeCalories = 0;
      if (energyGranted || !hitPermissionError) {
        activeCalories = await _readNumericTotal(
          _energyTypes,
          start,
          now,
          maxTotal: 15000,
        );
      }
      if (activeCalories <= 0 && (workoutGranted || !hitPermissionError)) {
        activeCalories = await _readNumericTotal(
          _workoutTypes,
          start,
          now,
          maxTotal: 15000,
        );
      }
      if (activeCalories <= 0 && (totalEnergyGranted || !hitPermissionError)) {
        final totalKcal = await _readNumericTotal(
          _totalEnergyTypes,
          start,
          now,
          maxTotal: 15000,
        );
        if (totalKcal > 0 && safeSteps >= 100) {
          // Conservative active estimate when only total energy is reported by Honor Health.
          activeCalories = (safeSteps * 0.04).round().clamp(0, totalKcal);
        }
      }

      // Attempt guarded optimistic reads for water & distance too so
      // Honor MagicOS / Android 14+ ROMs never drop granted metrics.
      final waterMl = !hitPermissionError || waterGranted
          ? await _readNumericTotal(
              _waterTypes,
              start,
              now,
              maxTotal: 10000,
              isWater: true,
            )
          : 0;
      final distanceMeters = !hitPermissionError
          ? await _readNumericTotal(
              _distanceTypes,
              start,
              now,
              maxTotal: 200000,
            )
          : 0;

      final waterConnected =
          !hitPermissionError && (waterGranted || waterMl > 0);

      if (!anyReportedGranted &&
          !readSucceededWithoutPermError &&
          safeSteps == 0 &&
          activeCalories == 0 &&
          waterMl == 0 &&
          distanceMeters == 0) {
        return const StepsReading(StepsStatus.notGranted);
      }

      _lastSync = DateTime.now();

      if (safeSteps <= 0 &&
          activeCalories <= 0 &&
          waterMl <= 0 &&
          distanceMeters <= 0) {
        return StepsReading(StepsStatus.noData, 0, 0, 0, 0, waterConnected);
      }
      final effectiveCalories = activeCalories > 0
          ? activeCalories
          : (safeSteps >= 100 ? (safeSteps * 0.04).round() : 0);
      return StepsReading(
        StepsStatus.ok,
        safeSteps,
        effectiveCalories,
        waterMl,
        distanceMeters,
        waterConnected,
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
      final now = at ?? DateTime.now();
      // Optimistically attempt hydration write even if hasPermissions() falsely
      // reports false on Honor MagicOS / Android 14+; SecurityException is caught.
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

  /// Writes a completed Helpy workout session to Health Connect when permitted.
  Future<bool> writeWorkoutCalories({
    required int kcal,
    required DateTime start,
    required DateTime end,
  }) async {
    if (!_supported || kcal <= 0 || kcal > 5000 || !end.isAfter(start)) {
      return false;
    }
    try {
      final isAndroid = _platform == TargetPlatform.android;
      await (_configured ??= _health.configure().timeout(_timeout));
      if (isAndroid &&
          !await _health.isHealthConnectAvailable().timeout(_timeout)) {
        return false;
      }
      final granted = await _hasPerm(
        const [HealthDataType.WORKOUT],
        const [HealthDataAccess.READ_WRITE],
      );
      if (!granted) return false;
      return await _health
          .writeWorkoutData(
            activityType: HealthWorkoutActivityType.STRENGTH_TRAINING,
            start: start,
            end: end,
            totalEnergyBurned: kcal,
            totalEnergyBurnedUnit: HealthDataUnit.KILOCALORIE,
          )
          .timeout(_timeout);
    } catch (_) {
      return false;
    }
  }
}
