import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/services/photo_food_suggestions.dart';

void main() {
  test('maps confident, specific labels to a catalog search in Spanish', () {
    expect(
      matchFoodLabel([
        (name: 'Food', confidence: 0.99),
        (name: 'Bread', confidence: 0.81),
        (name: ' Pizza ', confidence: 0.92),
      ]),
      'pizza',
    );
    expect(
      matchFoodLabel([
        (name: 'Salad', confidence: 0.60),
        (name: 'Plate', confidence: 0.95),
      ]),
      isNull,
    );
  });
}
