import 'package:material_ui/material_ui.dart';

/// Couleurs de la maquette, inspirées des pagnes tissés.
abstract final class Couleurs {
  static const bordeaux = Color(0xFF6A1232);
  static const encre = Color(0xFF2A0D17);
  static const rose = Color(0xFFD98A9F);
  static const rosePale = Color(0xFFF3D5DD);
  static const safran = Color(0xFFF2B632);
  static const vert = Color(0xFF0F5E5A);
  static const alerte = Color(0xFFA8330A);
}

ThemeData themeCotifam() {
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: Couleurs.bordeaux,
      primary: Couleurs.bordeaux,
      onPrimary: Colors.white,
      secondary: Couleurs.vert,
      onSecondary: Colors.white,
      surface: Colors.white,
      onSurface: Couleurs.encre,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
      errorMaxLines: 3,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(64, 52)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: const Size(64, 48)),
    ),
  );
}
