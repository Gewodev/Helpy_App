import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/models/user_profile.dart';

void main() {
  test(
    'under-18 profiles get growth-safe calorie and macro targets (never 0)',
    () {
      final profile = UserProfile.defaults.copyWith(
        age: 17,
        mainGoal: 'Recomposición Corporal',
        targetWeight: 60.0,
      );
      expect(profile.isTeenPlan, isTrue);
      expect(profile.caloricAdjustment, 0);
      expect(profile.targetCalories, greaterThanOrEqualTo(1600));
      expect(profile.proteinGoal, greaterThan(0));
      expect(profile.carbsGoal, greaterThan(0));
      expect(profile.fatGoal, greaterThan(0));
      expect(profile.estimatedWeeksToGoal, isNull);
    },
  );

  test('an 18-year-old choosing adolescent mode gets growth-safe targets', () {
    final profile = UserProfile.defaults.copyWith(age: 18);
    expect(profile.targetCalories, greaterThan(0));
    final teen = profile.copyWith(mainGoal: UserProfile.teenGoal);
    expect(teen.isTeenPlan, isTrue);
    expect(teen.targetCalories, greaterThanOrEqualTo(1600));
  });
}
