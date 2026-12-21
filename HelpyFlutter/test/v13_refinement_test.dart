import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/models/training_set.dart';
import 'package:helpy_flutter/models/user_profile.dart';
import 'package:helpy_flutter/widgets/muscle_map.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('UserProfile biological growth & gender cooldown', () {
    test('epiphyseal closure rules apply by biological sex (F<=18, M<=21)', () {
      const f18 = UserProfile(
        age: 18,
        weight: 56,
        height: 162,
        sex: 'F',
        mainGoal: 'Mantener Peso',
        activityLevel: 'Moderadamente Activo',
      );
      const f19 = UserProfile(
        age: 19,
        weight: 56,
        height: 162,
        sex: 'F',
        mainGoal: 'Mantener Peso',
        activityLevel: 'Moderadamente Activo',
      );
      const m21 = UserProfile(
        age: 21,
        weight: 72,
        height: 176,
        sex: 'M',
        mainGoal: 'Mantener Peso',
        activityLevel: 'Moderadamente Activo',
      );
      const m22 = UserProfile(
        age: 22,
        weight: 72,
        height: 176,
        sex: 'M',
        mainGoal: 'Mantener Peso',
        activityLevel: 'Moderadamente Activo',
      );

      expect(f18.isInBiologicalGrowthAge, isTrue);
      expect(f18.shouldShowHeightTracking, isTrue);
      expect(f19.isInBiologicalGrowthAge, isFalse);
      expect(f19.shouldShowHeightTracking, isFalse);
      expect(
        f19.copyWith(showHeightTracking: true).shouldShowHeightTracking,
        isTrue,
      );

      expect(m21.isInBiologicalGrowthAge, isTrue);
      expect(m21.shouldShowHeightTracking, isTrue);
      expect(m22.isInBiologicalGrowthAge, isFalse);
      expect(m22.shouldShowHeightTracking, isFalse);
    });

    test('gender change enforces 30-day cooldown window', () {
      const base = UserProfile(
        age: 25,
        weight: 70,
        height: 174,
        sex: 'M',
        mainGoal: 'Mantener Peso',
        activityLevel: 'Moderadamente Activo',
      );
      expect(base.canChangeGender, isTrue);
      expect(base.daysUntilNextGenderChange, 0);

      final recent = base.copyWith(
        lastGenderChangeIso: DateTime.now()
            .subtract(const Duration(days: 10))
            .toIso8601String(),
      );
      expect(recent.canChangeGender, isFalse);
      expect(recent.daysUntilNextGenderChange, inInclusiveRange(19, 21));

      final expired = base.copyWith(
        lastGenderChangeIso: DateTime.now()
            .subtract(const Duration(days: 31))
            .toIso8601String(),
      );
      expect(expired.canChangeGender, isTrue);
      expect(expired.daysUntilNextGenderChange, 0);
    });
  });

  group('AnatomyAtlas M & F', () {
    test('loads non-empty male and female SVG anatomy atlases', () async {
      final male = await AnatomyAtlas.load(sex: 'M');
      final female = await AnatomyAtlas.load(sex: 'F');

      expect(male.front.outline.getBounds().isEmpty, isFalse);
      expect(male.back.outline.getBounds().isEmpty, isFalse);
      expect(female.front.outline.getBounds().isEmpty, isFalse);
      expect(female.back.outline.getBounds().isEmpty, isFalse);
    });
  });

  group('Expanded exercise catalog integrity', () {
    test(
      'contains >= 450 unique exercises with valid timed flags & variants',
      () {
        expect(exercises.length, greaterThanOrEqualTo(450));
        final ids = exercises.map((e) => e.id).toList();
        expect(ids.toSet().length, ids.length);

        for (final timedId in const [
          'Dead_Hang',
          'Burpee',
          'Burpee_No_Pushup',
          'Pigeon_Stretch',
        ]) {
          final ex = exerciseById[timedId];
          expect(ex, isNotNull, reason: 'Missing $timedId');
          expect(ex!.isTimed, isTrue, reason: '$timedId should be timed');
        }

        final withVariants = exercises
            .where((e) => e.resolvedVariantExercises.isNotEmpty)
            .length;
        expect(withVariants, greaterThan(0));
      },
    );
  });

  group('Food & barcode assets integrity', () {
    test(
      'nutrition_catalog.json has unique entries & barcodes_pe.json >= 10000',
      () {
        final catalogRaw =
            jsonDecode(File('assets/nutrition_catalog.json').readAsStringSync())
                as List<dynamic>;
        expect(catalogRaw.length, greaterThanOrEqualTo(400));
        final catalogIds = catalogRaw
            .map((e) => (e as Map<String, dynamic>)['id'])
            .toSet();
        expect(catalogIds.length, catalogRaw.length);

        final barcodesRaw =
            jsonDecode(File('assets/barcodes_pe.json').readAsStringSync())
                as List<dynamic>;
        expect(barcodesRaw.length, greaterThanOrEqualTo(10000));
        final codes = barcodesRaw
            .map((e) => (e as Map<String, dynamic>)['code'])
            .toSet();
        expect(codes.length, barcodesRaw.length);
      },
    );
  });
}
