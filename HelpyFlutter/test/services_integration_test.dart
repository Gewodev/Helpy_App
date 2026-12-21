import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:health/health.dart';
import 'package:helpy_flutter/database/database_helper.dart';
import 'package:helpy_flutter/models/food_log.dart';
import 'package:helpy_flutter/models/food_result.dart';
import 'package:helpy_flutter/providers/app_provider.dart';
import 'package:helpy_flutter/screens/food_editor.dart';
import 'package:helpy_flutter/screens/search_screen.dart';
import 'package:helpy_flutter/services/food_rag_engine.dart';
import 'package:helpy_flutter/services/food_search_service.dart';
import 'package:helpy_flutter/services/gemini_service.dart';
import 'package:helpy_flutter/services/health_service.dart';
import 'package:helpy_flutter/theme/app_theme.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

void main() {
  test(
    'FoodSearchService caches queries, deduplicates barcodes, retries 503 and enforces 429 cooldown',
    () async {
      var now = DateTime(2026, 12, 14, 10, 0, 0);
      var calls = 0;
      var fail503Once = true;

      final client = MockClient((request) async {
        calls++;
        if (request.url.path == '/cgi/search.pl') {
          final q = request.url.queryParameters['search_terms'] ?? '';
          if (q == 'flaky' && fail503Once) {
            fail503Once = false;
            return http.Response('upstream down', 503);
          }
          if (q == 'ratelimit') {
            return http.Response(
              'too many',
              429,
              headers: {'retry-after': '45'},
            );
          }
          if (q == 'corrupt') {
            return http.Response('<html>502 Bad Gateway</html>', 200);
          }
          return http.Response(
            jsonEncode({
              'products': [
                {
                  'product_name_es': 'Yogur natural $q',
                  'brands': 'HelpyBrand, Extra',
                  'product_quantity_unit': 'ML',
                  'nutriments': {
                    'energy-kcal_100g': 62,
                    'proteins_100g': 4.1,
                    'carbohydrates_100g': 4.8,
                    'fat_100g': 3.0,
                  },
                },
              ],
            }),
            200,
          );
        }
        if (request.url.path == '/api/v2/product/7501055311224') {
          return http.Response(
            jsonEncode({
              'product': {
                'product_name': 'Bebida prueba',
                'product_quantity_unit': 'ML',
                'nutriments': {
                  'energy_100g': 167.36,
                  'proteins_100g': 0,
                  'carbohydrates_100g': 10,
                  'fat_100g': 0,
                },
              },
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final cachedDb = <String, String>{};
      final service = FoodSearchService.forTest(
        client: client,
        lookupBarcode: (code) async => cachedDb[code],
        cacheBarcode: (code, details) async => cachedDb[code] = details,
        now: () => now,
      );

      // 10-minute cache & in-flight deduplication.
      final pair = await (
        service.search('avena'),
        service.search('AVENA'),
      ).wait;
      expect(pair.$1.single.name, 'Yogur natural avena HelpyBrand');
      expect(pair.$2.single.serving, '100 ml');
      expect(calls, 1);

      now = now.add(const Duration(minutes: 11));
      await service.search('avena');
      expect(calls, 2);

      // Transient 503 retries once and recovers.
      final recovered = await service.search('flaky');
      expect(recovered.single.name, 'Yogur natural flaky HelpyBrand');
      expect(calls, 4);

      // Corrupt 200 body throws clean Spanish message without Dart JSON exception leak.
      await expectLater(
        service.search('corrupt'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            'Catálogo no disponible',
          ),
        ),
      );

      // 429 triggers Retry-After cooldown (next distinct query blocked locally without HTTP).
      await expectLater(
        service.search('ratelimit'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('límite temporal'),
          ),
        ),
      );
      final callsAt429 = calls;
      await expectLater(
        service.search('otro producto'),
        throwsA(isA<FormatException>()),
      );
      expect(calls, callsAt429);

      // Advance past 45s cooldown and verify barcode in-flight deduplication + local cache hit.
      now = now.add(const Duration(seconds: 46));
      final barcodePair = await (
        service.byBarcode('7501055311224'),
        service.byBarcode('7501055311224'),
      ).wait;
      expect(barcodePair.$1?.serving, '100 ml');
      expect(barcodePair.$1?.calories, closeTo(40, 0.2));
      expect(calls, callsAt429 + 1);

      // Subsequent barcode lookup resolves offline from cache without HTTP.
      final cachedHit = await service.byBarcode('7501055311224');
      expect(cachedHit?.name, 'Bebida prueba');
      expect(calls, callsAt429 + 1);

      // Invalid barcode rejects without HTTP.
      expect(await service.byBarcode('not-a-barcode'), isNull);
      expect(calls, callsAt429 + 1);
    },
  );

  test(
    'FoodSearchService enforces 8 req/min cap and clean network failure message',
    () async {
      var now = DateTime(2026, 12, 14, 11, 0, 0);
      final failing = FoodSearchService.forTest(
        client: MockClient((_) async => throw http.ClientException('offline')),
        now: () => now,
      );

      await expectLater(
        failing.search('quinoa'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            'No pudimos conectar con Open Food Facts. Revisa tu conexión.',
          ),
        ),
      );

      final okService = FoodSearchService.forTest(
        client: MockClient((_) async => http.Response('{"products":[]}', 200)),
        now: () => now,
      );
      for (var i = 0; i < 8; i++) {
        await okService.search('q$i');
      }
      await expectLater(
        okService.search('q8'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('Espera un momento'),
          ),
        ),
      );
    },
  );

  test(
    'GeminiService validates input, maps worker error codes and computes deterministic USDA nutrition',
    () async {
      final unconfigured = GeminiService(
        endpoint: 'http://insecure.example/estimate',
      );
      expect(unconfigured.isConfigured, isFalse);
      await expectLater(
        () => unconfigured.analyzeFoodImage(
          Uint8List.fromList([1, 2, 3]),
          'image/jpeg',
        ),
        throwsStateError,
      );

      late http.Response Function(http.Request) handler;
      final gemini = GeminiService(
        endpoint: 'https://worker.example/estimate',
        client: MockClient((req) async => handler(req)),
        loadCatalog: () async => const {
          'rice': (
            food: FoodResult(
              name: 'Arroz blanco cocido',
              source: 'USDA FoodData Central',
              serving: '100 g',
              calories: 130,
              protein: 2.69,
              carbs: 28.17,
              fat: 0.28,
            ),
            aliases: ['arroz'],
          ),
        },
      );
      expect(gemini.isConfigured, isTrue);

      await expectLater(
        gemini.analyzeFoodImage(Uint8List.fromList([1, 2, 3]), 'image/webp'),
        throwsA(isA<FormatException>()),
      );
      await expectLater(
        gemini.analyzeFoodImage(Uint8List(1500001), 'image/jpeg'),
        throwsA(isA<FormatException>()),
      );

      final jpeg = Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0]);
      handler = (_) =>
          http.Response(jsonEncode({'error': 'unidentified_food'}), 422);
      expect(await gemini.analyzeFoodImage(jpeg, 'image/jpeg'), isNull);

      handler = (_) => http.Response(jsonEncode({'error': 'daily_limit'}), 429);
      await expectLater(
        gemini.analyzeFoodImage(jpeg, 'image/jpeg'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            'Se alcanzó el límite diario de análisis por hoy.',
          ),
        ),
      );

      handler = (_) => http.Response('corrupt', 200);
      await expectLater(
        gemini.analyzeFoodImage(jpeg, 'image/jpeg'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            'La estimación no está disponible por ahora.',
          ),
        ),
      );

      handler = (_) => http.Response(
        jsonEncode({
          'name': 'Arroz cocido',
          'ingredients': [
            {'id': 'rice', 'grams': 200, 'confidence': 0.7},
          ],
        }),
        200,
      );
      final result = await gemini.analyzeFoodImage(jpeg, 'image/jpeg');
      expect(result?.calories, 260);
      expect(result?.source, 'Estimación por foto');
      expect(result?.source, isNot(contains('USDA')));
      expect(result?.details, contains('por confirmar'));
    },
  );

  test(
    'FoodSearchService handles partial macros, serving scaling and 12-digit UPC fallback',
    () async {
      http.Response jsonUtf8(Object body) => http.Response.bytes(
        utf8.encode(jsonEncode(body)),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
      final client = MockClient((req) async {
        if (req.url.path == '/api/v2/product/7751234567890') {
          return jsonUtf8({
            'product': {
              'product_name': 'Bebida isotónica',
              'serving_size': '250 ml',
              'serving_quantity': '250',
              'nutriments': {
                'energy-kcal_100g': 24,
                'carbohydrates_100g': '6,0',
              },
            },
          });
        }
        if (req.url.path == '/api/v2/product/7750000000018') {
          return jsonUtf8({
            'product': {
              'generic_name_es': 'Refresco por porción',
              'serving_size': '250 ml',
              'serving_quantity': 250,
              'nutriments': {
                'energy-kcal_serving': 110,
                'carbohydrates_serving': 27.5,
              },
            },
          });
        }
        if (req.url.path == '/api/v2/product/036000291452') {
          return jsonUtf8({
            'product': {
              'product_name': 'Snack UPC-12',
              'nutriments': {
                'energy-kcal_value': 450,
                'energy-kcal_unit': 'kcal',
                'proteins_100g': 7,
                'carbohydrates_100g': 65,
                'fat_100g': 18,
              },
            },
          });
        }
        if (req.url.host == 'pe.openfoodfacts.org' &&
            req.url.path == '/api/v2/product/7759999999996') {
          return jsonUtf8({
            'product': {
              'product_name': 'Leche evaporada peruana',
              'brands': 'Gloria',
              'nutriments': {
                'energy-kcal_100g': 134,
                'proteins_100g': 6.8,
                'carbohydrates_100g': 10.0,
                'fat_100g': 7.6,
              },
            },
          });
        }
        return http.Response('{}', 404);
      });

      final service = FoodSearchService.forTest(client: client);

      final partial = await service.byBarcode('7751234567890');
      expect(partial?.name, 'Bebida isotónica');
      expect(partial?.serving, '100 ml');
      expect(partial?.calories, 24);
      expect(partial?.carbs, 6.0);
      expect(partial?.protein, 0);
      expect(partial?.fat, 0);

      final scaled = await service.byBarcode('7750000000018');
      expect(scaled?.name, 'Refresco por porción');
      expect(scaled?.calories, closeTo(44, 0.1));
      expect(scaled?.carbs, closeTo(11, 0.1));
      expect(scaled?.serving, '100 ml');

      final upc12 = await service.byBarcode('0036000291452');
      expect(upc12?.name, 'Snack UPC-12');
      expect(upc12?.calories, 450);

      final peProduct = await service.byBarcode('7759999999996');
      expect(peProduct?.name, 'Leche evaporada peruana Gloria');
      expect(peProduct?.calories, 134);
    },
  );

  test(
    'GeminiService enforces HTTPS host rules without runtime URL override',
    () {
      final unconfigured = GeminiService(endpoint: '');
      expect(unconfigured.isConfigured, isFalse);
      expect(unconfigured.configuredHost, isNull);

      final insecure = GeminiService(
        endpoint: 'http://helpy-photo.workers.dev/estimate',
      );
      expect(insecure.isConfigured, isFalse);
      expect(insecure.configuredHost, isNull);

      final userInfo = GeminiService(
        endpoint: 'https://user@helpy-photo.workers.dev/estimate',
      );
      expect(userInfo.isConfigured, isFalse);
      expect(userInfo.configuredHost, isNull);

      final apiKeyLike = GeminiService(endpoint: 'AIzaSyFakeKeyNotAnUrl');
      expect(apiKeyLike.isConfigured, isFalse);
      expect(apiKeyLike.configuredHost, isNull);

      final configured = GeminiService(
        endpoint: 'https://helpy-photo.workers.dev/estimate',
      );
      expect(configured.isConfigured, isTrue);
      expect(configured.configuredHost, 'helpy-photo.workers.dev');
    },
  );

  test(
    'HealthService handles Android/iOS permissions, 0-step iOS readings and error recovery',
    () async {
      final fakeHealth = _FakeHealth();

      final web = HealthService.forTest(
        health: fakeHealth,
        platform: TargetPlatform.android,
        isWeb: true,
      );
      expect((await web.getStepsToday()).status, StepsStatus.unavailable);

      final android = HealthService.forTest(
        health: fakeHealth,
        platform: TargetPlatform.android,
        timeout: const Duration(milliseconds: 50),
      );
      fakeHealth.hcAvailable = false;
      expect((await android.getStepsToday()).status, StepsStatus.unavailable);
      expect(fakeHealth.installCalls, 0);
      expect(
        (await android.getStepsToday(requestPermission: true)).status,
        StepsStatus.unavailable,
      );
      expect(fakeHealth.installCalls, 1);

      fakeHealth.hcAvailable = true;
      fakeHealth.granted = false;
      // Guarded optimistic read returns noData (instead of blocking on MagicOS/Android 14+ hasPermissions).
      expect((await android.getStepsToday()).status, StepsStatus.noData);
      fakeHealth.grantOnRequest = true;
      fakeHealth.steps = 4321;
      fakeHealth.activeCalories = 215;
      final ok = await android.getStepsToday(requestPermission: true);
      expect(ok.status, StepsStatus.ok);
      expect(ok.steps, 4321);
      expect(ok.activeCalories, 215);

      // Timeout on configure() resets _configured and recovers cleanly on next read.
      final coldAndroid = HealthService.forTest(
        health: fakeHealth,
        platform: TargetPlatform.android,
        timeout: const Duration(milliseconds: 50),
      );
      fakeHealth.configureDelay = const Duration(milliseconds: 200);
      expect(
        (await coldAndroid.getStepsToday()).status,
        StepsStatus.unavailable,
      );
      fakeHealth.configureDelay = Duration.zero;
      expect((await coldAndroid.getStepsToday()).status, StepsStatus.ok);

      // Timeout on step query after configure also maps cleanly to unavailable.
      fakeHealth.stepsDelay = const Duration(milliseconds: 200);
      expect((await android.getStepsToday()).status, StepsStatus.unavailable);
      fakeHealth.stepsDelay = Duration.zero;
      expect((await android.getStepsToday()).status, StepsStatus.ok);

      // iOS 0 steps maps to noData so UI can offer permission link.
      final ios = HealthService.forTest(
        health: fakeHealth,
        platform: TargetPlatform.iOS,
      );
      fakeHealth.granted = null;
      fakeHealth.steps = 0;
      fakeHealth.activeCalories = 0;
      expect((await ios.getStepsToday()).status, StepsStatus.noData);

      // Partial grants (only WATER granted, steps null/denied) still return ok.
      final partialHealth = _PartialWaterHealth();
      final partialAndroid = HealthService.forTest(
        health: partialHealth,
        platform: TargetPlatform.android,
      );
      final partialReading = await partialAndroid.getStepsToday();
      expect(partialReading.status, StepsStatus.ok);
      expect(partialReading.steps, 0);
      expect(partialReading.waterMl, 750);
    },
  );

  testWidgets(
    'SearchScreen deduplicates repeated recent meals and FoodEditor flags visual estimates',
    (tester) async {
      await tester.runAsync(FoodSearchService.loadCatalog);
      final now = DateTime.now().millisecondsSinceEpoch;
      final app = _RecentFoodsProvider([
        for (var i = 0; i < 6; i++)
          FoodLog(
            id: i + 1,
            name: 'Pollo a la plancha',
            calories: 220,
            protein: 35,
            carbs: 0,
            fat: 6,
            timestamp: now - i * 1000,
          ),
        FoodLog(
          id: 20,
          name: 'Café con leche',
          calories: 90,
          protein: 4,
          carbs: 8,
          fat: 4,
          timestamp: now - 10000,
        ),
      ]);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppProvider>.value(
          value: app,
          child: MaterialApp(
            theme: AppTheme.light,
            home: SearchScreen(day: DateTime.now()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pollo a la plancha'), findsOneWidget);
      expect(find.text('Café con leche'), findsOneWidget);

      await tester.pumpWidget(
        ChangeNotifierProvider<AppProvider>.value(
          value: app,
          child: MaterialApp(
            theme: AppTheme.light,
            home: FoodEditor(
              day: DateTime.now(),
              food: const FoodResult(
                name: 'Plato mixto',
                serving: 'porción estimada',
                source: 'Estimación por foto · datos USDA',
                calories: 480,
                protein: 32,
                carbs: 48,
                fat: 14,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('estimación visual orientativa'),
        findsNothing,
      );
      expect(find.text('Plato mixto'), findsOneWidget);
    },
  );

  test(
    'FoodSearchService.byBarcode normalizes retail brands (Gloria, DOnofrio) via pe fallback',
    () async {
      final client = MockClient((request) async {
        if (request.url.host == 'world.openfoodfacts.org' &&
            request.url.path.contains('7750243043182')) {
          return http.Response(jsonEncode({'status': 0}), 404);
        }
        if (request.url.host == 'pe.openfoodfacts.org' &&
            request.url.path.contains('7750243043182')) {
          return http.Response(
            jsonEncode({
              'status': 1,
              'product': {
                'product_name_es': 'LECHE EVAPORADA ENTERA',
                'brands': 'GLORIA',
                'quantity': '250ml',
                'product_quantity_unit': 'ml',
                'nutriments': {
                  'energy-kcal_100g': 134,
                  'proteins_100g': 6.6,
                  'carbohydrates_100g': 10.2,
                  'fat_100g': 7.5,
                },
              },
            }),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path.contains('7613035224810')) {
          return http.Response(
            jsonEncode({
              'status': 1,
              'product': {
                'product_name_es': 'PANETON CLASICO',
                'brands': "D'ONOFRIO, Nestlé",
                'quantity': '900g',
                'nutriments': {
                  'energy-kcal_100g': 375,
                  'proteins_100g': 7.8,
                  'carbohydrates_100g': 56.0,
                  'fat_100g': 13.5,
                },
              },
            }),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response('{}', 404);
      });

      final service = FoodSearchService.forTest(
        client: client,
        lookupBarcode: (_) async => null,
        cacheBarcode: (_, _) async {},
      );
      final milk = await service.byBarcode('7750243043182');
      expect(milk, isNotNull);
      expect(milk!.name, 'Leche evaporada entera Gloria 250 ml');
      expect(milk.brand, 'Gloria');
      expect(milk.serving, '100 ml');

      final paneton = await service.byBarcode('7613035224810');
      expect(paneton, isNotNull);
      expect(paneton!.name, "Panetón clásico D'Onofrio 900 g");
      expect(paneton.brand, "D'Onofrio");
      expect(paneton.serving, '100 g');
    },
  );

  test(
    'FoodRagEngine expands regional Peruvian dishes with structured ingredient macros',
    () async {
      final catalog = await FoodSearchService.loadCatalog();
      expect(catalog.length, greaterThanOrEqualTo(135));
      for (final query in [
        'chaufa de pollo',
        'lomo saltado',
        'ceviche',
        'pachamanca',
        'juane',
        'tacacho con cecina',
        'rocoto relleno',
        'combinado',
      ]) {
        final dishes = await FoodRagEngine.instance.suggestDishes(query);
        expect(dishes, isNotEmpty, reason: query);
        final top = dishes.first;
        expect(top.description, isNotEmpty, reason: query);
        expect(top.ingredients, isNotEmpty, reason: query);
        final summedKcal = top.ingredients.fold<double>(
          0,
          (sum, i) => sum + i.caloriesFor(i.grams),
        );
        expect(
          (summedKcal - top.calories).abs(),
          lessThanOrEqualTo(8),
          reason: query,
        );
      }
    },
  );
}

class _RecentFoodsProvider extends AppProvider {
  _RecentFoodsProvider(this._foods) : super(db: DatabaseHelper.forTest());
  final List<FoodLog> _foods;

  @override
  Iterable<FoodLog> get recentFoods => _foods;
}

class _FakeHealth extends Health {
  bool hcAvailable = true;
  bool? granted = true;
  bool grantOnRequest = false;
  int? steps = 0;
  double activeCalories = 0;
  int installCalls = 0;
  Duration configureDelay = Duration.zero;
  Duration stepsDelay = Duration.zero;

  @override
  Future<void> configure() async {
    if (configureDelay > Duration.zero) {
      await Future<void>.delayed(configureDelay);
    }
  }

  @override
  Future<bool> isHealthConnectAvailable() async => hcAvailable;

  @override
  Future<void> installHealthConnect() async {
    installCalls++;
  }

  @override
  Future<bool?> hasPermissions(
    List<HealthDataType> types, {
    List<HealthDataAccess>? permissions,
  }) async => granted;

  @override
  Future<bool> requestAuthorization(
    List<HealthDataType> types, {
    List<HealthDataAccess>? permissions,
  }) async {
    if (grantOnRequest) granted = true;
    return grantOnRequest;
  }

  @override
  Future<int?> getTotalStepsInInterval(
    DateTime startTime,
    DateTime endTime, {
    bool includeManualEntry = true,
  }) async {
    if (stepsDelay > Duration.zero) {
      await Future<void>.delayed(stepsDelay);
    }
    return steps;
  }

  @override
  Future<List<HealthDataPoint>> getHealthDataFromTypes({
    required List<HealthDataType> types,
    Map<HealthDataType, HealthDataUnit>? preferredUnits,
    required DateTime startTime,
    required DateTime endTime,
    List<RecordingMethod> recordingMethodsToFilter = const [],
  }) async {
    if (activeCalories <= 0) return const [];
    return [
      HealthDataPoint(
        uuid: 'cal-1',
        value: NumericHealthValue(numericValue: activeCalories),
        type: HealthDataType.ACTIVE_ENERGY_BURNED,
        unit: HealthDataUnit.KILOCALORIE,
        dateFrom: startTime,
        dateTo: endTime,
        sourcePlatform: HealthPlatformType.googleHealthConnect,
        sourceDeviceId: 'watch-1',
        sourceId: 'com.huawei.health',
        sourceName: 'Reloj',
      ),
    ];
  }
}

class _PartialWaterHealth extends Health {
  @override
  Future<void> configure() async {}

  @override
  Future<bool> isHealthConnectAvailable() async => true;

  @override
  Future<bool?> hasPermissions(
    List<HealthDataType> types, {
    List<HealthDataAccess>? permissions,
  }) async => types.length == 1 && types.single == HealthDataType.WATER;

  @override
  Future<int?> getTotalStepsInInterval(
    DateTime startTime,
    DateTime endTime, {
    bool includeManualEntry = true,
  }) async => null;

  @override
  Future<List<HealthDataPoint>> getHealthDataFromTypes({
    required List<HealthDataType> types,
    Map<HealthDataType, HealthDataUnit>? preferredUnits,
    required DateTime startTime,
    required DateTime endTime,
    List<RecordingMethod> recordingMethodsToFilter = const [],
  }) async {
    if (!types.contains(HealthDataType.WATER)) return const [];
    return [
      HealthDataPoint(
        uuid: 'water-1',
        value: NumericHealthValue(numericValue: 0.75),
        type: HealthDataType.WATER,
        unit: HealthDataUnit.LITER,
        dateFrom: startTime,
        dateTo: endTime,
        sourcePlatform: HealthPlatformType.googleHealthConnect,
        sourceDeviceId: 'phone-1',
        sourceId: 'com.hihonor.health',
        sourceName: 'Honor Health',
      ),
    ];
  }
}
