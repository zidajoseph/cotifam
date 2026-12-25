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
  static const texteDoux = Color(0xFF6B4A55);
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
    // Sans l'animation qui suit le geste retour : verrouillé, ce geste
    // fermerait la page cachée derrière l'écran de code.
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        ...const PageTransitionsTheme().builders,
        TargetPlatform.android: const FadeForwardsPageTransitionsBuilder(),
      },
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

/// Bande de couleurs qui rappelle un pagne tissé. Purement décorative.
class BandeTissee extends StatelessWidget {
  const BandeTissee({super.key});

  static const _bandes = [
    (Couleurs.safran, 12),
    (Colors.white, 2),
    (Couleurs.vert, 20),
    (Colors.white, 2),
    (Couleurs.rose, 16),
    (Colors.white, 2),
    (Couleurs.safran, 6),
    (Couleurs.bordeaux, 18),
    (Colors.white, 2),
    (Couleurs.vert, 20),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 14,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (couleur, largeur) in _bandes)
            Expanded(
              flex: largeur,
              child: ColoredBox(color: couleur),
            ),
        ],
      ),
    );
  }
}

/// Message mis en avant dans une page.
class Encadre extends StatelessWidget {
  const Encadre(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Couleurs.rosePale,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(texte, style: const TextStyle(color: Couleurs.encre)),
    ),
  );
}
