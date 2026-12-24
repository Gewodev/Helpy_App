import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:helpy_flutter/services/food_search_service.dart';
import 'package:helpy_flutter/services/gemini_service.dart';
import 'package:helpy_flutter/services/supabase_service.dart';

void main() {
  test('gs1RegionForBarcode and atwaterCheck validate PE barcodes and fiber', () {
    expect(gs1RegionForBarcode('7750243000109'), 'PE');
    expect(gs1RegionForBarcode('7801234567895'), 'CL');
    expect(gs1RegionForBarcode('7861234567893'), 'EC');

    final highFiber = atwaterCheck(165, 10, 25, 5, fiber: 10);
    expect(highFiber.ok, isTrue);
    expect(highFiber.deltaPct, closeTo(0, 0.1));

    final broken = atwaterCheck(520, 8, 10, 4);
    expect(broken.ok, isFalse);
  });

  test('FoodSearchService.byBarcodeDetailed resolves L1, L2 Edge, L4 and L5 miss', () async {
    // 1. L1 SQLite cache hit (zero HTTP calls).
    var httpCalls = 0;
    final l1 = FoodSearchService.forTest(
      client: MockClient((_) async {
        httpCalls++;
        return http.Response('{}', 404);
      }),
      edgeEndpoint: 'https://edge.helpy.test/estimate',
      lookupBarcode: (_) async => jsonEncode({
        'product_name_es': 'Avena Gloria',
        'brands': 'Gloria',
        'nutriments': {
          'energy-kcal_100g': 375,
          'proteins_100g': 13,
          'carbohydrates_100g': 66,
          'fat_100g': 7,
        },
      }),
    );
    final resL1 = await l1.byBarcodeDetailed('7750243000109');
    expect(resL1.sourceLayer, 'L1_SQLITE');
    expect(resL1.region, 'PE');
    expect(resL1.food?.calories, 375);
    expect(httpCalls, 0);

    // 2. L2 Supabase via Edge Cascade (caches hit locally).
    String? cachedCode;
    final l2 = FoodSearchService.forTest(
      client: MockClient((req) async {
        expect(req.url.host, 'edge.helpy.test');
        expect(req.url.path, '/barcode/7750243000109');
        expect(req.url.queryParameters['region'], 'PE');
        return http.Response(
          jsonEncode({
            'gtin13': '7750243000109',
            'found': true,
            'sourceLayer': 'L2_SUPABASE',
            'productName': 'Leche evaporada',
            'brandName': 'Gloria',
            'baseUnit': 'ml',
            'servingSize': '100 ml',
            'atwaterOk': true,
            'per100g': {
              'energyKcal': 134,
              'proteinG': 6.8,
              'carbsG': 10,
              'fatG': 7.6,
            },
          }),
          200,
        );
      }),
      edgeEndpoint: 'https://edge.helpy.test/estimate',
      lookupBarcode: (_) async => null,
      cacheBarcode: (code, _) async => cachedCode = code,
    );
    final resL2 = await l2.byBarcodeDetailed('7750243000109');
    expect(resL2.sourceLayer, 'L2_SUPABASE');
    expect(resL2.food?.source, 'Helpy Cloud');
    expect(cachedCode, '7750243000109');

    // 3. L5 miss triggers Scan-to-Add OCR with prefill.
    final l5 = FoodSearchService.forTest(
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'gtin13': '7750243000109',
            'found': false,
            'sourceLayer': 'L5_MISS',
            'actionRequired': 'TRIGGER_LABEL_OCR',
            'prefill': {'productName': 'Galleta Local', 'brandName': 'Bodega'},
          }),
          200,
        ),
      ),
      edgeEndpoint: 'https://edge.helpy.test/estimate',
      lookupBarcode: (_) async => null,
    );
    final resL5 = await l5.byBarcodeDetailed('7750243000109');
    expect(resL5.food, isNull);
    expect(resL5.sourceLayer, 'L5_MISS');
    expect(resL5.actionRequired, 'TRIGGER_LABEL_OCR');
    expect(resL5.prefillName, 'Galleta Local');
  });

  test('GeminiService.analyzeLabelImage calls /label with GTIN-13 header', () async {
    String? sentPath;
    String? sentGtin;
    final gemini = GeminiService(
      endpoint: 'https://edge.helpy.test/estimate',
      client: MockClient((req) async {
        sentPath = req.url.path;
        sentGtin = req.headers['X-Helpy-GTIN13'];
        return http.Response(
          jsonEncode({
            'gtin13': '7750243000109',
            'productName': 'Yogurt griego',
            'brandName': 'Gloria',
            'baseUnit': 'g',
            'atwaterOk': true,
            'atwaterDeltaPct': 2.1,
            'per100g': {
              'energyKcal': 80,
              'proteinG': 8,
              'carbsG': 6,
              'fatG': 4,
            },
          }),
          200,
        );
      }),
    );
    final jpeg = Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0]);
    final result = await gemini.analyzeLabelImage(
      jpeg,
      'image/jpeg',
      gtin13: '7750243000109',
    );
    expect(sentPath, '/label');
    expect(sentGtin, '7750243000109');
    expect(result?.calories, 80);
    expect(result?.protein, 8);
    expect(result?.source, 'Lectura IA de etiqueta');
  });

  test('SupabaseService calls resolve_barcode_l2 and submit_scan_to_add RPCs', () async {
    final paths = <String>[];
    final supa = SupabaseService(
      url: 'https://supa.helpy.test',
      publishableKey: 'sb_pub_test',
      client: MockClient((req) async {
        paths.add(req.url.path);
        return http.Response(
          jsonEncode({'status': 'PENDING', 'consensus_votes': 1}),
          200,
        );
      }),
    );
    await supa.resolveBarcodeL2('7750243000109');
    const session = SupabaseSession(
      userId: 'u-1',
      email: 'a@b.pe',
      accessToken: 'tok',
      refreshToken: 'ref',
      expiresAtMs: 9999999999999,
    );
    final queued = await supa.submitScanToAdd(
      session,
      gtin13: '7750243000109',
      canonicalName: 'Leche Gloria',
      energyKcal: 134,
      proteinG: 6.8,
      carbsG: 10,
      fatG: 7.6,
    );
    expect(paths, [
      '/rest/v1/rpc/resolve_barcode_l2',
      '/rest/v1/rpc/submit_scan_to_add',
    ]);
    expect(queued?['status'], 'PENDING');
  });
}
