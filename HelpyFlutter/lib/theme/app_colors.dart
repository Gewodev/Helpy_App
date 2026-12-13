import 'package:flutter/material.dart';

// Minimal, warm-monochrome palette. One ink colour, muted data colours.
const Color bg = Color(0xFFF7F7F5);
const Color surface = Color(0xFFFFFFFF);
const Color ink = Color(0xFF141414);
const Color inkSoft = Color(0xFF6B6B6B);
const Color inkFaint = Color(0xFFA6A6A3);
const Color line = Color(0xFFE9E9E6);
const Color fill = Color(0xFFF0F0ED);

const Color danger = Color(0xFFC94A4A);
const Color success = Color(0xFF3F8F63);

const Color cCalories = Color(0xFFD9733B);
const Color cProtein = Color(0xFFC95468);
const Color cCarbs = Color(0xFF4E9467);
const Color cFat = Color(0xFFC99A2E);
const Color cWater = Color(0xFF3F7FBF);
const Color cSteps = Color(0xFF6A62BF);

Color bmiColor(double bmi) =>
    bmi < 18.5 ? cFat : bmi < 25 ? success : bmi < 30 ? cCalories : danger;
