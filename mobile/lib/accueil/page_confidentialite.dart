import 'package:material_ui/material_ui.dart';

import '../ecrans/formulaire.dart';
import '../partage/exterieur.dart';
import '../registre.dart';

/// L'essentiel de docs/confidentialite.md, lisible sans connexion. Les deux
/// textes doivent dire la même chose.
class PageConfidentialite extends StatelessWidget {
  const PageConfidentialite({super.key, required this.exterieur});

  final Exterieur exterieur;

  static final politique = Uri.parse(
    'https://github.com/zidajoseph/cotifam/blob/main/docs/confidentialite.md',
  );

  static const _points = [
    (
      'Tout reste sur ce téléphone',
      'Noms, numéros, montants, photos et historique sont enregistrés ici '
          'seulement. L’éditeur de Cotifam ne reçoit rien.',
    ),
    (
      'Ni compte en ligne, ni publicité',
      'Cotifam ne se connecte pas à Internet et ne mesure pas ce que tu fais.',
    ),
    (
      'Tes SMS ne sont pas lus',
      'Cotifam ne voit que le texte que tu colles. Il en garde le montant, le '
          'nom, le numéro, la date et la référence.',
    ),
    (
      'Tu décides de ce qui sort',
      'Une image, un message, un rappel WhatsApp ou une sauvegarde ne partent '
          'que si tu les envoies.',
    ),
    (
      'Effacer',
      'Désinstaller Cotifam supprime toutes les données de ce téléphone. Les '
          'fichiers déjà envoyés sont à supprimer là où ils se trouvent.',
    ),
  ];

  @override
  Widget build(BuildContext context) => PageSimple(
    titre: 'Confidentialité',
    enfants: [
      for (final (titre, texte) in _points)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [TitreSection(titre), Text(texte)],
        ),
      OutlinedButton.icon(
        onPressed: () => tenter(context, () async {
          if (!await exterieur.ouvrirPage(politique)) {
            throw const Regle('La page ne s’est pas ouverte.');
          }
        }, echec: 'La page ne s’est pas ouverte.'),
        icon: const Icon(Icons.open_in_new),
        label: const Text('Lire la politique complète'),
      ),
    ],
  );
}
