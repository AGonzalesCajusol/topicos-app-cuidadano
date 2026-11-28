import 'package:flutter/material.dart';

abstract final class AppColors {
  static const primary = Color(0xFF168447);
  static const darkGreen = Color(0xFF0F6335);
  static const softGreen = Color(0xFFEAF5EE);
  static const text = Color(0xFF111111);
  static const secondaryText = Color(0xFF666666);
  static const border = Color(0xFFE5E5E5);
  static const background = Color(0xFFF8FAF9);
  static const error = Color(0xFFB3261E);
}

abstract final class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
  static const section = 40.0;
}

abstract final class AppRadius {
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const pill = 999.0;
}

abstract final class AppElevation {
  static const none = 0.0;
  static const low = 1.0;
  static const medium = 3.0;
}
