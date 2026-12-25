import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../cotifam.dart';
import '../ecrans/formulaire.dart';
import '../famille/page_creation.dart';
import '../sauvegarde/page_restauration.dart';
import '../theme.dart';
import 'page_confidentialite.dart';

/// Version affichée, fournie à la construction par `--dart-define=VERSION=...`.
const versionApp = String.fromEnvironment('VERSION', defaultValue: 'locale');

class PageAccueil extends StatelessWidget {
  const PageAccueil({super.key, required this.app});

  final Cotifam app;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // L'heure et la batterie en clair : cette page n'a pas de barre de titre
      // pour s'en charger.
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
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
                                builder: (_) => PageCreation(app: app),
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
                                ouvrirRestauration(context, app.sauvegarde),
                            child: const Text('Restaurer une sauvegarde'),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Aucun compte à créer. Les données restent sur ce '
                            'téléphone.\nVersion $versionApp',
                            style: textes.bodyMedium?.copyWith(
                              color: Couleurs.rosePale,
                            ),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                            ),
                            onPressed: () => ouvrir<void>(
                              context,
                              PageConfidentialite(exterieur: app.exterieur),
                            ),
                            child: const Text('Confidentialité'),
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
      ),
    );
  }
}
