import 'package:material_ui/material_ui.dart';

import '../famille/gestion_famille.dart';
import '../famille/page_creation.dart';
import '../sauvegarde/gestion_sauvegarde.dart';
import '../sauvegarde/page_restauration.dart';
import '../theme.dart';

/// Version affichée, fournie à la construction par `--dart-define=VERSION=...`.
const versionApp = String.fromEnvironment('VERSION', defaultValue: 'locale');

class PageAccueil extends StatelessWidget {
  const PageAccueil({
    super.key,
    required this.gestion,
    required this.sauvegarde,
  });

  final GestionFamille gestion;
  final GestionSauvegarde sauvegarde;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: Couleurs.bordeaux,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const BandeTissee(),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cotifam',
                            style: textes.displayMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Les cotisations de la famille, claires pour tous.',
                            style: textes.titleLarge?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: Couleurs.safran,
                            foregroundColor: Couleurs.encre,
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => PageCreation(gestion: gestion),
                            ),
                          ),
                          child: const Text('Créer ma famille'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Couleurs.rose),
                          ),
                          onPressed: () =>
                              ouvrirRestauration(context, sauvegarde),
                          child: const Text('Restaurer une sauvegarde'),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Aucun compte à créer. Les données restent sur ce '
                          'téléphone.\nVersion de test $versionApp',
                          style: textes.bodyMedium?.copyWith(
                            color: Couleurs.rosePale,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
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
