import 'package:flutter/foundation.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';

const _catalogQueries = {
  'bread': 'pan',
  'burrito': 'burrito',
  'cappuccino': 'capuchino',
  'cheeseburger': 'hamburguesa con queso',
  'chocolate': 'chocolate',
  'coffee': 'café',
  'cookie': 'galleta',
  'couscous': 'cuscús',
  'doughnut': 'dona',
  'french fries': 'papas fritas',
  'gelato': 'helado',
  'hot dog': 'hot dog',
  'ice cream': 'helado',
  'pizza': 'pizza',
  'salad': 'ensalada',
  'sandwich': 'sándwich',
  'sushi': 'sushi',
};

String? matchFoodLabel(Iterable<({String name, double confidence})> labels) {
  String? best;
  var confidence = 0.72;
  for (final label in labels) {
    final query = _catalogQueries[label.name.trim().toLowerCase()];
    if (query != null && label.confidence >= confidence) {
      best = query;
      confidence = label.confidence;
    }
  }
  return best;
}

/// Returns a search suggestion, never a measured portion or a logged meal.
Future<String?> suggestFoodInPhoto(String path) async {
  if (kIsWeb ||
      (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS)) {
    return null;
  }
  final labeler = ImageLabeler(
    options: ImageLabelerOptions(confidenceThreshold: 0.72),
  );
  try {
    final labels = await labeler.processImage(InputImage.fromFilePath(path));
    return matchFoodLabel(
      labels.map((label) => (name: label.label, confidence: label.confidence)),
    );
  } catch (_) {
    return null;
  } finally {
    await labeler.close().catchError((Object _) {});
  }
}
