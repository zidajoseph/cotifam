import '../caisse/modeles.dart';
import '../dates.dart';
import '../famille/modeles.dart';
import '../registre.dart';
import '../stockage/donnees.dart';
import 'calculs.dart';

/// `Mensuelle`, `Tous les 3 mois`…
String afficherRythme(int mois) => switch (mois) {
  1 => 'Tous les mois',
  12 => 'Tous les ans',
  _ => 'Tous les $mois mois',
};

class GestionCotisations {
  GestionCotisations(this._registre);

  final Registre _registre;

  Donnees get _donnees => _registre.donnees;

  /// Vrai tant que rien ne dépend des périodes : elles peuvent être refaites.
  bool get rienDePaye =>
      !_donnees.actives.any((o) => o.type == TypeOperation.cotisation) &&
      !_donnees.echeances.any((e) => e.dispense != null);

  /// Dernière période commencée, ou `null` si la première est à venir.
  Periode? get periodeEnCours => _donnees.periodes.lastOrNull;

  Periode get prochaine =>
      periodeSuivante(_registre.famille, _donnees.periodes);

  /// Crée les périodes commencées depuis la dernière ouverture.
  Future<void> mettreAJour() async {
    if (_registre.donneesOuNul == null) return;
    final changement = _completer(_registre.famille);
    if (changement.periodes.isEmpty && changement.echeances.isEmpty) return;
    await _registre.ecrire(changement, const []);
  }

  /// Ajoute à la famille les périodes et les échéances qui lui manquent.
  Changement _completer(Famille famille, {bool refaire = false}) {
    final periodes = refaire ? <Periode>[] : _donnees.periodes;
    final nouvelles = periodesManquantes(
      famille,
      periodes,
      _registre.aujourdhui,
    );
    return Changement(
      famille: famille,
      refairePeriodes: refaire,
      periodes: nouvelles,
      echeances: echeancesManquantes(famille, [
        ...periodes,
        ...nouvelles,
      ], refaire ? const [] : _donnees.echeances),
    );
  }

  /// Change les montants et le calendrier. Tant que rien n'est payé, tout est
  /// refait. Ensuite, le changement vaut pour les prochaines périodes ;
  /// [desMaintenant] applique aussi les montants à la période en cours.
  Future<void> regler({
    required Map<String, int> paliers,
    required DateTime premierMois,
    required int rythme,
    required int? jourEcheance,
    bool desMaintenant = false,
  }) async {
    _registre.exiger(Droit.administrer);
    final f = _registre.famille;
    final refaire = rienDePaye;
    final premier = paliers.keys.first;
    final nouvelle = f
        .copie(
          paliers: paliers,
          membres: [
            for (final m in f.membres)
              paliers.containsKey(m.palier) ? m : m.copie(palier: premier),
          ],
        )
        .avecCalendrier(
          premierMois: refaire ? premierMois : f.premierMois,
          rythme: rythme,
          jourEcheance: jourEcheance,
        );
    final enCours = periodeEnCours;
    final notes = [
      if (f.parPaliers != nouvelle.parPaliers)
        decrireMontants(nouvelle)
      else
        for (final MapEntry(key: code, value: montant) in paliers.entries)
          if (f.paliers[code] != montant)
            '${f.parPaliers ? 'Palier $code' : 'Cotisation'} : '
                '${afficherMontant(f.paliers[code] ?? 0)} devient '
                '${afficherMontant(montant)}',
      if (f.rythme != rythme || f.jourEcheance != jourEcheance)
        decrireCalendrier(nouvelle),
      if (f.premierMois != nouvelle.premierMois)
        'Première cotisation : ${afficherMois(nouvelle.premierMois)}',
    ];
    if (notes.isEmpty) return;
    if (refaire) {
      return _registre.ecrire(_completer(nouvelle, refaire: true), notes);
    }
    await _registre.ecrire(
      Changement(
        famille: nouvelle,
        echeances: [
          if (desMaintenant && enCours != null)
            for (final m in nouvelle.membres) ?_retarifer(nouvelle, m, enCours),
        ],
      ),
      [
        ...notes,
        desMaintenant && enCours != null
            ? 'Montants appliqués dès ${enCours.nom}'
            : 'Changement appliqué à partir '
                  '${periodeSuivante(nouvelle, _donnees.periodes).nomApresDe}',
      ],
    );
  }

  Echeance? _retarifer(Famille f, Membre m, Periode p) {
    final e = _donnees
        .echeancesDe(m.id)
        .where((e) => e.debut == p.debut)
        .firstOrNull;
    return e == null
        ? null
        : Echeance(
            membreId: m.id,
            debut: p.debut,
            montant: f.paliers[m.palier]!,
            dispense: e.dispense,
          );
  }

  /// Complète l'enregistrement d'un membre : les échéances d'un nouveau, et
  /// le nouveau palier d'un ancien si [desMaintenant].
  Changement pourMembre(
    Famille famille,
    Membre membre, {
    required bool desMaintenant,
  }) {
    final manquantes = _completer(famille);
    final enCours = periodeEnCours;
    return Changement(
      famille: famille,
      periodes: manquantes.periodes,
      echeances: [
        ...manquantes.echeances,
        if (desMaintenant && enCours != null)
          ?_retarifer(famille, membre, enCours),
      ],
    );
  }

  /// Dispense le membre depuis la période en cours jusqu'au jour [jusqua],
  /// exclu. `null` : sans date de fin.
  Future<void> dispenser(
    Membre membre, {
    required String motif,
    required DateTime? jusqua,
  }) async {
    _registre.exiger(Droit.tenirCaisse);
    final texte = motif.trim();
    if (texte.isEmpty) throw const Regle('Indique le motif de la dispense.');
    await _changerDispense(
      membre.avecDispense(jusqua ?? DateTime.utc(9999), texte),
      texte,
      jusqua == null
          ? '${membre.nom} est dispensé sans date de fin : $texte'
          : '${membre.nom} est dispensé jusqu’à fin '
                '${afficherMois(ajouterMois(jusqua, -1))} : $texte',
    );
  }

  Future<void> leverDispense(Membre membre) async {
    _registre.exiger(Droit.tenirCaisse);
    return _changerDispense(
      membre.avecDispense(null, null),
      null,
      '${membre.nom} n’est plus dispensé',
    );
  }

  Future<void> _changerDispense(Membre membre, String? motif, String note) {
    final f = _registre.famille;
    final debut = periodeEnCours?.debut;
    return _registre.ecrire(
      Changement(
        famille: f.copie(
          membres: [for (final m in f.membres) m.id == membre.id ? membre : m],
        ),
        echeances: [
          for (final e in _donnees.echeancesDe(membre.id))
            if (e.debut == debut)
              Echeance(
                membreId: e.membreId,
                debut: e.debut,
                montant: e.montant,
                dispense: motif,
              ),
        ],
      ),
      [note],
    );
  }

  /// Note ce que le membre devait, ou avait payé d'avance, avant Cotifam.
  Future<void> changerReport(Membre membre, int report) async {
    _registre.exiger(Droit.tenirCaisse);
    if (report == membre.report) return;
    final f = _registre.famille;
    await _registre.ecrire(
      Changement(
        famille: f.copie(
          membres: [
            for (final m in f.membres)
              m.id == membre.id ? m.copie(report: report) : m,
          ],
        ),
      ),
      [
        '${membre.nom}, avant Cotifam : ${switch (report) {
          0 => 'à jour',
          > 0 => '${afficherMontant(report)} d’avance',
          _ => '${afficherMontant(-report)} de retard',
        }}',
      ],
    );
  }
}

String decrireMontants(Famille f) {
  if (!f.parPaliers) {
    return 'Cotisation : ${afficherMontant(f.paliers.values.first)} pour tous';
  }
  final montants = [
    for (final MapEntry(key: code, value: montant) in f.paliers.entries)
      '$code ${afficherMontant(montant)}',
  ].join(', ');
  return 'Cotisation par paliers : $montants';
}

String decrireCalendrier(Famille f) {
  final jour = switch (f.jourEcheance) {
    null => 'le dernier jour',
    1 => 'le 1er',
    final j => 'le $j',
  };
  final mois = f.rythme == 1 ? 'du mois' : 'du dernier mois';
  return '${afficherRythme(f.rythme)}, à payer au plus tard $jour $mois';
}
