import 'package:material_ui/material_ui.dart';

import '../cotifam.dart';
import '../ecrans/formulaire.dart';
import '../famille/modeles.dart';
import 'modeles.dart';

/// Liste des événements proposés : ajouter, renommer, masquer.
class PageEvenements extends StatelessWidget {
  const PageEvenements({super.key, required this.app});

  final Cotifam app;

  Future<void> _nommer(BuildContext context, Evenement? e) async {
    final nom = await demanderTexte(
      context,
      titre: e == null ? 'Nouvel événement' : 'Renommer ${e.nom}',
      champ: 'Nom',
      action: e == null ? 'Ajouter' : 'Renommer',
    );
    if (nom == null || !context.mounted) return;
    await tenter(
      context,
      () => app.cagnottes.enregistrerEvenement(
        Evenement(
          id: e?.id ?? nouvelId(),
          nom: nom,
          masque: e?.masque ?? false,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app.registre,
    builder: (context, _) => PageSimple(
      titre: 'Événements',
      enfants: [
        const Text(
          'Masquer un événement le retire des choix, sans toucher aux '
          'cagnottes existantes.',
        ),
        OutlinedButton.icon(
          onPressed: () => _nommer(context, null),
          icon: const Icon(Icons.add),
          label: const Text('Ajouter un événement'),
        ),
        for (final e in app.registre.donnees.evenements)
          Row(
            children: [
              Expanded(child: Text(e.nom)),
              IconButton(
                onPressed: () => _nommer(context, e),
                tooltip: 'Renommer ${e.nom}',
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                onPressed: () => tenter(
                  context,
                  () => app.cagnottes.enregistrerEvenement(
                    Evenement(id: e.id, nom: e.nom, masque: !e.masque),
                  ),
                ),
                tooltip: '${e.masque ? 'Afficher' : 'Masquer'} ${e.nom}',
                icon: Icon(
                  e.masque
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              ),
            ],
          ),
      ],
    ),
  );
}
