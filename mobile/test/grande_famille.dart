import 'package:cotifam/cagnottes/modeles.dart';
import 'package:cotifam/caisse/modeles.dart';
import 'package:cotifam/cotifam.dart';
import 'package:cotifam/cotisations/calculs.dart';
import 'package:cotifam/dates.dart';
import 'package:cotifam/famille/modeles.dart';
import 'package:cotifam/stockage/donnees.dart';

/// 60 membres qui paient chaque mois depuis 5 ans, avec 5 cagnottes. Le
/// dernier n'a jamais rien payé. À ouvrir ensuite avec `registre.charger`.
Future<void> remplirGrandeFamille(Cotifam app) async {
  final jour = app.registre.aujourdhui;
  final premier = ajouterMois(moisDe(jour), -59);
  final membres = [
    for (var i = 0; i < 60; i++)
      Membre(
        id: 'm$i',
        nom: 'Prénom$i Nom-de-famille',
        palier: 'A',
        admin: i == 0,
        tresorier: i == 0,
        numeros: [Numero('${10000000 + i}')],
      ),
  ];
  final famille = Famille(
    id: 'f',
    nom: 'Nombreuse',
    moi: 'm0',
    paliers: const {'A': 5000},
    membres: membres,
    premierMois: premier,
  );
  final periodes = periodesManquantes(famille, const [], jour);
  var rang = 0;
  Operation operation(
    TypeOperation type,
    int montant,
    DateTime date, {
    String? membreId,
    String? cagnotteId,
  }) => Operation(
    id: 'o${rang++}',
    type: type,
    montant: montant,
    date: date,
    membreId: membreId,
    cagnotteId: cagnotteId,
    motif: type == TypeOperation.depense ? 'Motif' : null,
    auteur: membres.first.nom,
    creeLe: date,
  );
  await app.registre.stockage.enregistrer(
    Changement(
      famille: famille,
      periodes: periodes,
      echeances: echeancesManquantes(famille, periodes, const []),
      operations: [
        for (final p in periodes) ...[
          for (final m in membres.take(59))
            operation(TypeOperation.cotisation, 5000, p.debut, membreId: m.id),
          operation(TypeOperation.depense, -100000, p.debut),
        ],
        for (var c = 0; c < 5; c++)
          for (final m in membres.take(40))
            operation(
              TypeOperation.contribution,
              2000,
              jour,
              membreId: m.id,
              cagnotteId: 'c$c',
            ),
      ],
      cagnottes: [
        for (var c = 0; c < 5; c++)
          Cagnotte(
            id: 'c$c',
            titre: 'Cagnotte $c',
            evenementId: 'mariage',
            creeLe: jour,
            participants: {for (final m in membres) m.id: null},
          ),
      ],
    ),
    [
      for (var i = 0; i < rang; i++)
        Entree(quand: jour, auteur: membres.first.nom, texte: 'Ligne $i'),
    ],
  );
}
