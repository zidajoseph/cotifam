import '../caisse/gestion_caisse.dart';
import '../caisse/modeles.dart';
import '../dates.dart';
import '../famille/modeles.dart';
import '../registre.dart';
import '../stockage/donnees.dart';
import 'bilan_cagnotte.dart';
import 'modeles.dart';

class GestionCagnottes {
  GestionCagnottes(this._registre, this._caisse);

  final Registre _registre;
  final GestionCaisse _caisse;

  Donnees get _d => _registre.donnees;

  BilanCagnotte bilan(Cagnotte c) => BilanCagnotte(_d, c);

  // Événements

  Future<void> enregistrerEvenement(Evenement saisi) async {
    _registre.exiger(Droit.tenirCaisse);
    final nom = saisi.nom.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (nom.isEmpty) throw const Regle('Indique un nom.');
    if (_d.evenements.any(
      (e) => e.id != saisi.id && e.nom.toLowerCase() == nom.toLowerCase(),
    )) {
      throw const Regle('Cet événement existe déjà.');
    }
    final ancien = _d.evenements.where((e) => e.id == saisi.id).firstOrNull;
    await _registre.ecrire(
      Changement(
        famille: _registre.famille,
        evenements: [Evenement(id: saisi.id, nom: nom, masque: saisi.masque)],
      ),
      [
        if (ancien == null) 'Événement ajouté : $nom',
        if (ancien != null && ancien.nom != nom)
          'Événement ${ancien.nom} renommé $nom',
        if (ancien != null && ancien.masque != saisi.masque)
          saisi.masque ? 'Événement masqué : $nom' : 'Événement affiché : $nom',
      ],
    );
  }

  // Cagnottes

  /// Montant demandé à un membre, `null` s'il est libre.
  static int? montantPour(
    Membre m,
    Participation participation,
    Map<String, int> montants,
  ) => switch (participation) {
    Participation.libre => null,
    Participation.fixe => montants['A'],
    Participation.paliers => montants[m.palier],
  };

  /// Crée la cagnotte, ou remplace celle qui porte le même identifiant.
  Future<Cagnotte> enregistrer({
    Cagnotte? ancienne,
    required String titre,
    required String evenementId,
    String? membreId,
    String? personne,
    int? objectif,
    DateTime? limite,
    required Participation participation,
    Map<String, int> montants = const {},
    required Set<String> participants,
  }) async {
    _registre.exiger(Droit.tenirCaisse);
    if (ancienne != null) _verifierOuverte(ancienne);
    final nom = titre.trim();
    if (nom.isEmpty) throw const Regle('Donne un titre à la cagnotte.');
    if (participants.isEmpty) {
      throw const Regle('Choisis au moins une personne qui participe.');
    }
    final demandes = participation == Participation.libre
        ? const <String, int>{}
        : montants;
    // Un changement de palier du membre ne change pas ce qui lui a été demandé.
    final memesMontants =
        ancienne != null &&
        ancienne.participation == participation &&
        ancienne.montants.length == demandes.length &&
        demandes.entries.every((e) => ancienne.montants[e.key] == e.value);
    final cagnotte = Cagnotte(
      id: ancienne?.id ?? nouvelId(),
      titre: nom,
      evenementId: evenementId,
      creeLe: ancienne?.creeLe ?? _registre.maintenant(),
      membreId: membreId,
      personne: membreId == null && (personne ?? '').trim().isNotEmpty
          ? personne!.trim()
          : null,
      objectif: objectif == 0 ? null : objectif,
      limite: limite,
      participation: participation,
      montants: demandes,
      participants: {
        for (final m in _registre.famille.membres)
          if (participants.contains(m.id))
            m.id: memesMontants && ancienne.participants.containsKey(m.id)
                ? ancienne.participants[m.id]
                : montantPour(m, participation, demandes),
      },
    );
    final notes = _decrire(ancienne, cagnotte);
    if (notes.isEmpty) return cagnotte;
    await _registre.ecrire(
      Changement(famille: _registre.famille, cagnottes: [cagnotte]),
      notes,
    );
    return cagnotte;
  }

  List<String> _decrire(Cagnotte? avant, Cagnotte c) {
    final quoi = 'Cagnotte « ${c.titre} »';
    String participation(Cagnotte c) => switch (c.participation) {
      Participation.libre => 'participation libre',
      Participation.fixe => '${afficherMontant(c.montants['A']!)} par personne',
      Participation.paliers => [
        for (final MapEntry(key: code, value: montant) in c.montants.entries)
          '$code ${afficherMontant(montant)}',
      ].join(', '),
    };
    if (avant == null) {
      return ['$quoi créée, ${participation(c)}'];
    }
    String qui(Cagnotte c) => c.membreId == null
        ? c.personne ?? 'personne'
        : _registre.famille.membre(c.membreId!).nom;
    String noms(Iterable<String> ids) =>
        ids.map((id) => _registre.famille.membre(id).nom).join(', ');
    final ajoutes = c.participants.keys.where(
      (id) => !avant.participants.containsKey(id),
    );
    final retires = avant.participants.keys.where(
      (id) => !c.participants.containsKey(id),
    );
    return [
      if (avant.titre != c.titre)
        'Cagnotte « ${avant.titre} » renommée ${c.titre}',
      if (avant.evenementId != c.evenementId)
        '$quoi, événement : ${_d.evenement(c.evenementId).nom}',
      if (qui(avant) != qui(c)) '$quoi, pour : ${qui(c)}',
      if (avant.objectif != c.objectif)
        '$quoi, objectif : '
            '${c.objectif == null ? 'aucun' : afficherMontant(c.objectif!)}',
      if (avant.limite != c.limite)
        '$quoi, date limite : '
            '${c.limite == null ? 'aucune' : afficherJour(c.limite!)}',
      if (participation(avant) != participation(c))
        '$quoi, ${participation(c)}',
      if (ajoutes.isNotEmpty) '$quoi, participants ajoutés : ${noms(ajoutes)}',
      if (retires.isNotEmpty) '$quoi, participants retirés : ${noms(retires)}',
    ];
  }

  void _verifierOuverte(Cagnotte c) {
    if (!c.ouverte) throw const Regle('Cette cagnotte est close.');
  }

  /// Ferme la cagnotte. Le reste va à [beneficiaire], ou dans la caisse
  /// commune s'il est `null`. Un manque est couvert par la caisse commune.
  Future<void> cloturer(Cagnotte cagnotte, {String? beneficiaire}) async {
    _registre.exiger(Droit.tenirCaisse);
    _verifierOuverte(cagnotte);
    final quand = _registre.maintenant();
    final solde = _d.solde(cagnotte.id);
    final poches = {..._d.pochesDe(cagnotte.id)};
    final lien = nouvelId();
    Operation ligne(
      TypeOperation type,
      int montant,
      String? numero, {
      String? cagnotteId,
      String? tiers,
    }) => Operation(
      id: nouvelId(),
      type: type,
      montant: montant,
      date: jourDe(quand),
      numero: numero,
      cagnotteId: cagnotteId,
      tiers: tiers,
      motif: type == TypeOperation.remise
          ? null
          : solde < 0
          ? 'Manque de la cagnotte ${cagnotte.titre}'
          : 'Reste de la cagnotte ${cagnotte.titre}',
      lien: lien,
      auteur: _registre.acteur.nom,
      creeLe: quand,
    );

    final operations = <Operation>[];
    final aRemettre = beneficiaire != null && solde > 0 ? solde : 0;
    if (aRemettre > 0) {
      final nom = beneficiaire!.trim();
      if (nom.isEmpty) throw const Regle('Indique à qui le reste est remis.');
      var encore = aRemettre;
      for (final numero in poches.keys.toList()) {
        final part = poches[numero]!.clamp(0, encore);
        if (part == 0) continue;
        poches[numero] = poches[numero]! - part;
        encore -= part;
        operations.add(
          ligne(
            TypeOperation.remise,
            -part,
            numero,
            cagnotteId: cagnotte.id,
            tiers: nom,
          ),
        );
      }
    }
    // Ce qui est encore quelque part passe, au même endroit, à la caisse
    // commune : la cagnotte finit à zéro partout.
    for (final MapEntry(key: numero, value: montant) in poches.entries) {
      if (montant == 0) continue;
      operations
        ..add(
          ligne(
            TypeOperation.transfert,
            -montant,
            numero,
            cagnotteId: cagnotte.id,
          ),
        )
        ..add(ligne(TypeOperation.transfert, montant, numero));
    }
    await _registre.ecrire(
      Changement(
        famille: _registre.famille,
        cagnottes: [cagnotte.fermee(quand)],
        operations: operations,
      ),
      [
        'Cagnotte « ${cagnotte.titre} » close. ${switch (solde) {
          0 => 'Il ne reste rien',
          < 0 => 'Manque de ${afficherMontant(-solde)} couvert par la caisse commune',
          _ when aRemettre > 0 => 'Reste de ${afficherMontant(solde)} remis à ${beneficiaire!.trim()}',
          _ => 'Reste de ${afficherMontant(solde)} versé dans la caisse commune',
        }}',
      ],
    );
  }

  /// Rouvre la cagnotte et annule ce que la clôture avait fait du reste.
  Future<void> rouvrir(Cagnotte cagnotte, String motif) async {
    _registre.exiger(Droit.tenirCaisse);
    if (cagnotte.ouverte) throw const Regle('Cette cagnotte est ouverte.');
    final texte = motif.trim();
    if (texte.isEmpty) throw const Regle('Indique le motif.');
    final reste = _d.actives.where(
      (o) =>
          o.cagnotteId == cagnotte.id &&
          (o.type == TypeOperation.remise || o.type == TypeOperation.transfert),
    );
    await _registre.ecrire(
      Changement(
        famille: _registre.famille,
        cagnottes: [cagnotte.fermee(null)],
        corrections: reste.isEmpty
            ? const []
            : _caisse.corriger(reste.first, 'Cagnotte rouverte : $texte'),
      ),
      ['Cagnotte « ${cagnotte.titre} » rouverte. Motif : $texte'],
    );
  }
}
