import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/models/training_set.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every exercise bundles both demonstration images', () async {
    for (final exercise in exercises) {
      for (final frame in [0, 1]) {
        final asset = await rootBundle.load(exercise.photo(frame));
        expect(asset.lengthInBytes, greaterThan(1000), reason: exercise.id);
      }
    }
  });

  test('estimates the Epley maximum only for tested repetition counts', () {
    expect(estimateOneRepMax(60, 1), 60);
    expect(estimateOneRepMax(60, 10), closeTo(80, .01));
    expect(estimateOneRepMax(60, 13), isNull);
    expect(estimateOneRepMax(0, 8), isNull);
  });
}
