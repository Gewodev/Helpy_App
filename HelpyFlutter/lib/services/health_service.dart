import 'package:flutter/foundation.dart';
import 'package:health/health.dart';

enum StepsStatus { unknown, unavailable, notGranted, noData, ok }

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
  static const _types = [HealthDataType.STEPS];
  static const _access = [HealthDataAccess.READ];

  TargetPlatform get _platform => _platformOverride ?? defaultTargetPlatform;

  bool get _supported =>
      !(kIsWeb || _webOverride) &&
      (_platform == TargetPlatform.android || _platform == TargetPlatform.iOS);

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
          .hasPermissions(_types, permissions: _access)
          .timeout(_timeout);
      if (granted != true && requestPermission) {
        granted = await _health.requestAuthorization(
          _types,
          permissions: _access,
        );
      }
      // HealthKit does not expose read permission status to the app.
      if (granted == false || (isAndroid && granted != true)) {
        return const StepsReading(StepsStatus.notGranted);
      }

      final now = DateTime.now();
      final steps = await _health
          .getTotalStepsInInterval(DateTime(now.year, now.month, now.day), now)
          .timeout(_timeout);
      if (isAndroid && steps == null) {
        return const StepsReading(StepsStatus.unavailable);
      }
      return steps == null || steps <= 0
          ? const StepsReading(StepsStatus.noData)
          : StepsReading(StepsStatus.ok, steps);
    } catch (_) {
      _configured = null;
      return const StepsReading(StepsStatus.unavailable);
    }
  }
}
