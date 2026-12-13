import 'package:flutter/material.dart';

// Minimal, warm-monochrome palette. One ink colour, muted data colours.
const Color bg = Color(0xFFF4F5EF);
const Color surface = Color(0xFFFFFFFF);
const Color ink = Color(0xFF17271F);
const Color inkSoft = Color(0xFF52645A);
const Color inkFaint = Color(0xFF627369);
const Color line = Color(0xFFDCE5DB);
const Color fill = Color(0xFFE7EFE5);
const Color brandGreen = Color(0xFF124B3B);
const Color brandLime = Color(0xFFE1F5A7);

const Color danger = Color(0xFFC94A4A);
const Color success = Color(0xFF3F8F63);

const Color cCalories = Color(0xFFD9733B);
const Color cProtein = Color(0xFF9A405E);
const Color cCarbs = Color(0xFF27744F);
const Color cFat = Color(0xFF895711);
const Color cWater = Color(0xFF3F7FBF);
const Color cSteps = Color(0xFF6A62BF);

Color bmiColor(double bmi) => bmi < 18.5
    ? cFat
    : bmi < 25
    ? success
    : bmi < 30
    ? cCalories
    : danger;
