import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/models/user_profile.dart';

void main() {
  test(
    'under-18 profiles have a diary without adult calorie or weight targets',
    () {
      final profile = UserProfile.defaults.copyWith(
        age: 17,
        mainGoal: 'Recomposición Corporal',
        targetWeight: 60.0,
      );
      expect(profile.isTeenPlan, isTrue);
      expect(profile.caloricAdjustment, 0);
      expect(profile.targetCalories, 0);
      expect(profile.proteinGoal, 0);
      expect(profile.carbsGoal, 0);
      expect(profile.fatGoal, 0);
      expect(profile.estimatedWeeksToGoal, isNull);
    },
  );

  test('an 18-year-old may choose adolescent mode', () {
    final profile = UserProfile.defaults.copyWith(age: 18);
    expect(profile.targetCalories, greaterThan(0));
    expect(profile.copyWith(mainGoal: UserProfile.teenGoal).targetCalories, 0);
  });
}
