import 'package:flutter/material.dart';

class BomokoTokens {
  const BomokoTokens._();

  static const Color bg900 = Color(0xFFFFFFFF);
  static const Color bg850 = Color(0xFFFFFFFF);
  static const Color bg800 = Color(0xFFEFF3FF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceStrong = Color(0xFFEFF3FF);
  static const Color gold500 = Color(0xFFFFAE5E);
  static const Color gold600 = Color(0xFFDC5945);
  static const Color gold100 = Color(0xFFFFF6EB);
  static const Color gold200 = Color(0xFFFFE7CC);
  static const Color gold300 = Color(0xFFFFC875);
  static const Color neutral050 = Color(0xFFEFF3FF);
  static const Color neutral200 = Color(0xFFDFE2F0);
  static const Color indigo700 = Color(0xFF372D70);
  static const Color indigo800 = Color(0xFF372D70);
  static const Color indigo900 = Color(0xFF251D52);
  static const Color indigo50 = Color(0xFFEFF3FF);
  static const Color indigo100 = Color(0xFFEFF3FF);
  static const Color borderSoft = Color(0xFFDFE2F0);
  static const Color textPrimary = Color(0xFF231C47);
  static const Color textSecondary = Color(0xFF5D587A);
  static const Color stateSuccess = Color(0xFF1F7A4D);
  static const Color stateWarning = Color(0xFFB4690E);
  static const Color stateError = Color(0xFFC23B28);

  static const Color encre = textPrimary;
  static const Color perle = Color(0xFFCBCAD0);
  static const Color dore = Color(0xFFC48A44);
  static const Color brun = Color(0xFF8A5A1E);
  static const Color corail = Color(0xFFDC5945);
  static const Color clairSurViolet = Color(0xFFDCDAF0);

  static const Radius radius16 = Radius.circular(12);
  static const Radius radius24 = Radius.circular(16);
  static const BorderRadius borderRadius16 = BorderRadius.all(radius16);
  static const BorderRadius borderRadius24 = BorderRadius.all(radius24);

  static const double grid = 8;
  static const double pagePadding = 16;

  // Aplats de la charte : le type LinearGradient reste pour les écrans existants.
  static const LinearGradient pageGradient = LinearGradient(
    colors: [bg900, bg900],
  );
  static const LinearGradient heroGradient = LinearGradient(
    colors: [indigo800, indigo800],
  );
  static const LinearGradient ctaGradient = LinearGradient(
    colors: [gold500, gold500],
  );
}
