import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/models/training_set.dart';
import 'package:helpy_flutter/widgets/muscle_map.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('both anatomical views parse and select the expected zones', () async {
    final atlas = await AnatomyAtlas.load();
    expect(atlas.front.muscles, containsAll([Muscle.chest, Muscle.adductors]));
    expect(atlas.back.muscles, containsAll([Muscle.upperBack, Muscle.glutes]));
    expect(atlas.front.pick(const Offset(322, 382)), Muscle.chest);
    expect(atlas.front.pick(Offset.zero), isNull);
    expect(atlas.back.outline.getBounds().left, greaterThan(724));
  });
}
