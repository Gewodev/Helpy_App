import 'package:flutter/material.dart';

// iOS Base Palette
const Color pureBlack = Color(0xFF000000);
const Color pureWhite = Color(0xFFFFFFFF);
const Color iosBgLight = Color(0xFFF2F2F7); // Grouped background color
const Color iosCardLight = Color(0xFFFFFFFF);
const Color darkText = Color(0xFF000000);
const Color secondaryDarkText = Color(0xFF3C3C43); // iOS secondary label
const Color mediumGray = Color(0xFF8E8E93);
const Color lightGraySurface = Color(0xFFE5E5EA);

// Cupertino UI Colors
const Color iosBlue = Color(0xFF007AFF);
const Color iosGreen = Color(0xFF34C759);
const Color iosOrange = Color(0xFFFF9500);
const Color iosRed = Color(0xFFFF3B30);
const Color iosYellow = Color(0xFFFFCC00);
const Color iosPink = Color(0xFFFF2D55);
const Color iosIndigo = Color(0xFF5856D6);
const Color iosTeal = Color(0xFF30B0C7);

// Functional Colors
const Color macroProtein = Color(0xFFFF2D55); // Vibrant iOS Pink/Red
const Color macroCarbs = Color(0xFF34C759);   // System Green
const Color macroFat = Color(0xFFFECB2E);     // Warm System Yellow
const Color colorCalories = Color(0xFFFF9500); // System Orange
const Color colorWater = Color(0xFF007AFF);    // System Blue
const Color colorSteps = Color(0xFF5856D6);    // System Indigo

// Premium Gradients
const LinearGradient calorieGradient = LinearGradient(
  colors: [Color(0xFFFF9500), Color(0xFFFF3B30)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

const LinearGradient proteinGradient = LinearGradient(
  colors: [Color(0xFFFF2D55), Color(0xFFFF5E7E)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

const LinearGradient carbsGradient = LinearGradient(
  colors: [Color(0xFF34C759), Color(0xFF4CD964)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

const LinearGradient fatGradient = LinearGradient(
  colors: [Color(0xFFFECB2E), Color(0xFFFFD60A)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

const LinearGradient waterGradient = LinearGradient(
  colors: [Color(0xFF007AFF), Color(0xFF5AC8FA)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

const LinearGradient stepsGradient = LinearGradient(
  colors: [Color(0xFF5856D6), Color(0xFF8987E8)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);
