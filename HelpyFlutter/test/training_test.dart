import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/models/training_set.dart';

void main() {
  test('estimates the Epley maximum only for tested repetition counts', () {
    expect(estimateOneRepMax(60, 1), 60);
    expect(estimateOneRepMax(60, 10), closeTo(80, .01));
    expect(estimateOneRepMax(60, 13), isNull);
    expect(estimateOneRepMax(0, 8), isNull);
  });
}
