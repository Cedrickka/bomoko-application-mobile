import 'package:bomoko_mobile/src/theme/bomoko_tokens.dart';
import 'package:flutter/material.dart';

/// Thème repris de la feuille de style du site bomokonamindule.com.
class BomokoTheme {
  const BomokoTheme._();

  static const _repli = ['Inter', 'Roboto'];

  static TextStyle _titre(double taille, {double hauteur = 1.12}) => TextStyle(
    fontFamily: 'AndesNeue',
    fontFamilyFallback: _repli,
    fontWeight: FontWeight.w900,
    fontSize: taille,
    height: hauteur,
    letterSpacing: 0,
    color: BomokoTokens.indigo800,
  );

  static TextStyle _texte(
    double taille, {
    FontWeight graisse = FontWeight.w500,
    Color couleur = BomokoTokens.textPrimary,
    double hauteur = 1.45,
  }) => TextStyle(
    fontFamily: 'Acumin',
    fontFamilyFallback: _repli,
    fontWeight: graisse,
    fontSize: taille,
    height: hauteur,
    letterSpacing: 0,
    color: couleur,
  );

  static final _forme = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(10),
  );
  static const _marges = EdgeInsets.symmetric(horizontal: 18, vertical: 12);
  static final _bouton = _texte(
    15.5,
    graisse: FontWeight.w800,
    hauteur: 1.2,
  ).copyWith(color: null);

  static OutlineInputBorder _champ(Color couleur, [double epaisseur = 1.2]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: couleur, width: epaisseur),
      );

  static final ThemeData light = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    fontFamily: 'Acumin',
    fontFamilyFallback: _repli,
    scaffoldBackgroundColor: Colors.white,
    splashFactory: InkRipple.splashFactory,
    colorScheme: const ColorScheme.light(
      primary: BomokoTokens.indigo800,
      primaryContainer: BomokoTokens.neutral050,
      onPrimaryContainer: BomokoTokens.indigo800,
      secondary: BomokoTokens.gold500,
      secondaryContainer: BomokoTokens.neutral050,
      onSecondaryContainer: BomokoTokens.indigo800,
      surface: Colors.white,
      surfaceTint: Colors.transparent,
      surfaceContainerLow: Colors.white,
      surfaceContainer: Colors.white,
      surfaceContainerHigh: Colors.white,
      surfaceContainerHighest: BomokoTokens.neutral050,
      outline: BomokoTokens.perle,
      outlineVariant: BomokoTokens.neutral200,
      error: BomokoTokens.stateError,
      onPrimary: Colors.white,
      onSecondary: BomokoTokens.indigo900,
      onSurface: BomokoTokens.textPrimary,
      onSurfaceVariant: BomokoTokens.textSecondary,
      onError: Colors.white,
    ),
    appBarTheme: AppBarTheme(
      centerTitle: false,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      foregroundColor: BomokoTokens.indigo800,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: const Border(bottom: BorderSide(color: BomokoTokens.neutral200)),
      titleTextStyle: _titre(20),
    ),
    textTheme: TextTheme(
      displayLarge: _titre(42, hauteur: 1.05),
      displayMedium: _titre(38, hauteur: 1.05),
      displaySmall: _titre(34, hauteur: 1.08),
      headlineLarge: _titre(32),
      headlineMedium: _titre(27),
      headlineSmall: _titre(23),
      titleLarge: _titre(20, hauteur: 1.2),
      titleMedium: _texte(
        17,
        graisse: FontWeight.w800,
        couleur: BomokoTokens.indigo800,
        hauteur: 1.25,
      ),
      titleSmall: _texte(
        15,
        graisse: FontWeight.w800,
        couleur: BomokoTokens.indigo800,
        hauteur: 1.3,
      ),
      bodyLarge: _texte(16),
      bodyMedium: _texte(15, couleur: BomokoTokens.textSecondary),
      bodySmall: _texte(
        13.5,
        couleur: BomokoTokens.textSecondary,
        hauteur: 1.4,
      ),
      labelLarge: _texte(
        15,
        graisse: FontWeight.w800,
        couleur: BomokoTokens.indigo800,
        hauteur: 1.2,
      ),
      labelMedium: _texte(
        13.5,
        graisse: FontWeight.w800,
        couleur: BomokoTokens.indigo800,
        hauteur: 1.25,
      ),
      labelSmall: _texte(12.5, couleur: BomokoTokens.textSecondary),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: BomokoTokens.neutral200),
      ),
      elevation: 0,
      margin: EdgeInsets.zero,
    ),
    dividerTheme: const DividerThemeData(
      color: BomokoTokens.neutral200,
      space: 1,
      thickness: 1,
    ),
    iconTheme: const IconThemeData(color: BomokoTokens.indigo800),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: BomokoTokens.gold500,
      linearTrackColor: BomokoTokens.neutral050,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: _champ(BomokoTokens.perle),
      enabledBorder: _champ(BomokoTokens.perle),
      focusedBorder: _champ(BomokoTokens.indigo800, 2),
      errorBorder: _champ(BomokoTokens.stateError),
      focusedErrorBorder: _champ(BomokoTokens.stateError, 2),
      labelStyle: _texte(15, couleur: BomokoTokens.textSecondary),
      hintStyle: _texte(15, couleur: BomokoTokens.textSecondary),
      helperStyle: _texte(13, couleur: BomokoTokens.textSecondary),
      floatingLabelStyle: _texte(
        15,
        graisse: FontWeight.w800,
        couleur: BomokoTokens.indigo800,
      ),
      prefixIconColor: BomokoTokens.textSecondary,
      suffixIconColor: BomokoTokens.indigo800,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: BomokoTokens.indigo800,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(48, 48),
        padding: _marges,
        textStyle: _bouton,
        shape: _forme,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: BomokoTokens.indigo800,
        side: const BorderSide(color: BomokoTokens.indigo800, width: 1.4),
        minimumSize: const Size(48, 48),
        padding: _marges,
        textStyle: _bouton,
        shape: _forme,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: _marges,
        textStyle: _bouton,
        shape: _forme,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: BomokoTokens.indigo800,
        minimumSize: const Size(48, 44),
        textStyle: _bouton,
        shape: _forme,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: BomokoTokens.indigo800),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        shape: _forme,
        textStyle: _bouton,
        foregroundColor: BomokoTokens.indigo800,
        selectedForegroundColor: Colors.white,
        selectedBackgroundColor: BomokoTokens.indigo800,
        side: const BorderSide(color: BomokoTokens.neutral200),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: BomokoTokens.gold500,
      foregroundColor: BomokoTokens.indigo900,
      elevation: 0,
      highlightElevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: BomokoTokens.indigo800,
      titleTextStyle: _texte(
        16,
        graisse: FontWeight.w800,
        couleur: BomokoTokens.indigo800,
        hauteur: 1.3,
      ),
      subtitleTextStyle: _texte(
        14,
        couleur: BomokoTokens.textSecondary,
        hauteur: 1.35,
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: BomokoTokens.indigo800,
      unselectedLabelColor: BomokoTokens.textSecondary,
      labelStyle: _bouton,
      unselectedLabelStyle: _bouton,
      indicatorColor: BomokoTokens.gold500,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: BomokoTokens.neutral200,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: BomokoTokens.neutral050,
      disabledColor: Colors.white,
      checkmarkColor: BomokoTokens.indigo800,
      side: const BorderSide(color: BomokoTokens.neutral200),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      labelStyle: _texte(
        14,
        graisse: FontWeight.w800,
        couleur: BomokoTokens.indigo800,
        hauteur: 1.2,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titleTextStyle: _titre(21, hauteur: 1.2),
      contentTextStyle: _texte(15, couleur: BomokoTokens.textSecondary),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: BomokoTokens.indigo900,
      actionTextColor: BomokoTokens.gold500,
      contentTextStyle: _texte(15, couleur: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 66,
      indicatorColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (etats) => _texte(
          12.5,
          graisse: FontWeight.w800,
          hauteur: 1.1,
          couleur: etats.contains(WidgetState.selected)
              ? BomokoTokens.indigo800
              : BomokoTokens.textSecondary,
        ),
      ),
    ),
  );
}
