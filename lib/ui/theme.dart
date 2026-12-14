import 'package:flutter/material.dart';

/// Palette « wireframe » : niveaux de gris + UN seul accent.
///
/// Contrastes (WCAG 2.x) calculés contre le blanc :
///  - ink   #1A1A1A  ≈ 17:1   (texte)
///  - muted #595959  ≈ 7:1    (texte secondaire)
///  - line  #767676  ≈ 4,5:1  (bordures des composants, seuil UI = 3:1)
///  - accent #1F5FBF ≈ 6,1:1  (et texte blanc sur accent ≈ 6,1:1)
/// La grille et les séparateurs sont décoratifs (pas d'exigence de contraste).
abstract final class Wf {
  static const Color accent = Color(0xFF1F5FBF);
  static const Color tint = Color(0xFFDCE8F8); // teinte claire de l'accent
  static const Color ink = Color(0xFF1A1A1A);
  static const Color muted = Color(0xFF595959);
  static const Color line = Color(0xFF767676);
  static const Color paper = Color(0xFFFFFFFF);
  static const Color fill = Color(0xFFEDEDED);
  static const Color gridMinor = Color(0xFFEEEEEE);
  static const Color gridMajor = Color(0xFFDADADA);

  /// Unité de la grille (dp). Tout l'espacement est un multiple de 8.
  static const double unit = 8;

  /// Taille minimale d'une cible tactile (dp).
  static const double target = 48;

  static const double radius = 4;
}

ThemeData buildWireframeTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: Wf.accent,
    onPrimary: Colors.white,
    primaryContainer: Wf.tint,
    onPrimaryContainer: Wf.ink,
    secondary: Wf.accent,
    onSecondary: Colors.white,
    secondaryContainer: Wf.tint,
    onSecondaryContainer: Wf.ink,
    // Un seul accent : l'« erreur » reste en encre, pas de rouge.
    error: Wf.ink,
    onError: Colors.white,
    surface: Wf.paper,
    onSurface: Wf.ink,
    onSurfaceVariant: Wf.muted,
    outline: Wf.line,
    outlineVariant: Wf.gridMajor,
    surfaceContainerLowest: Wf.paper,
    surfaceContainerLow: Wf.paper,
    surfaceContainer: Wf.paper,
    surfaceContainerHigh: Wf.paper,
    surfaceContainerHighest: Wf.fill,
  );

  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(Wf.radius),
  );
  final inputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(Wf.radius),
    borderSide: const BorderSide(color: Wf.line),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Wf.paper,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    visualDensity: VisualDensity.standard,
    dividerTheme: const DividerThemeData(color: Wf.gridMajor, space: 1),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: Wf.ink,
        fontSize: 22,
        fontWeight: FontWeight.w600,
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: Wf.accent,
      foregroundColor: Colors.white,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: shape,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(Wf.target, Wf.target),
        shape: shape,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(Wf.target, Wf.target),
        shape: shape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(Wf.target, Wf.target),
        shape: shape,
        side: const BorderSide(color: Wf.line),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Wf.paper,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      indicatorColor: Wf.tint,
      indicatorShape: shape,
      labelTextStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Wf.ink),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? Wf.accent : Wf.ink,
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Wf.paper,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: Wf.line),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(Wf.target, Wf.target),
        shape: shape,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Wf.paper,
      border: inputBorder,
      enabledBorder: inputBorder,
      focusedBorder: inputBorder.copyWith(
        borderSide: const BorderSide(color: Wf.accent, width: 2),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Wf.paper,
      selectedColor: Wf.tint,
      side: const BorderSide(color: Wf.line),
      shape: shape,
      labelStyle: const TextStyle(color: Wf.ink, fontSize: 14),
    ),
    checkboxTheme: CheckboxThemeData(
      side: const BorderSide(color: Wf.line, width: 2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: Wf.accent,
      linearTrackColor: Wf.fill,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: Wf.paper,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
        side: BorderSide(color: Wf.line),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Wf.ink,
      contentTextStyle: TextStyle(color: Colors.white, fontSize: 14),
      actionTextColor: Colors.white,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(0, Wf.target)),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Wf.accent
              : Colors.transparent,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.selected) ? Colors.white : Wf.ink,
        ),
        side: const WidgetStatePropertyAll(BorderSide(color: Wf.line)),
      ),
    ),
  );
}
