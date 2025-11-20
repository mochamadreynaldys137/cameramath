import 'package:camera_math/core/theme_default/colors/dark_mode.dart';
import 'package:camera_math/core/theme_default/colors/light_mode.dart';
import 'package:flutter/material.dart';

class MainTheme {
  static final ThemeData light = lightMode;
  static final ThemeData dark = darkMode;

  static ThemeData getTheme(bool isDarkMode) {
    return isDarkMode ? dark : light;
  }
}
