import 'dart:typed_data';

import '../famille/modeles.dart';
import '../famille/telephone.dart';
import '../registre.dart';
import '../stockage/donnees.dart';
import 'modeles.dart';

/// `Orange Money 76 00 00 01`, ou `Espèces`.
String nommerPoche(Famille f, String? numero) {
  if (numero == null) return 'Espèces';
  for (final m in f.membres) {
    for (final n in m.numeros) {
      if (n.valeur == numero && n.service != null) {
        return '${n.service} ${afficherNumero(numero)}';
      }
    }
  }
  return afficherNumero(numero);
}

/// Mouvements d'argent. Ils s'ajoutent et se corrigent, sans jamais
/// disparaître.
class GestionCaisse {
  GestionCaisse(this._registre);

  final Registre _registre;

  Donnees get _donnees => _registre.donnees;

  /// Endroits où l'argent peut se trouver : les espèces, les numéros de dépôt
  /// actuels, et les anciens qui ne sont pas vides.
  List<String?> get poches => {
    null,
    for (final n in _registre.famille.tresorier?.numeros ?? const <Numero>[])
      if (n.service != null) n.valeur,
    for (final MapEntry(key: numero, value: solde) in _donnees.poches.entries)
      if (solde != 0) numero,
  }.toList();

  /// Endroit le plus garni, proposé d'abord pour une sortie.
  String? pocheLaPlusRemplie(String? cagnotteId) {
    final soldes = _donnees.pochesDe(cagnotteId);
    return poches.reduce((a, b) => (soldes[b] ?? 0) > (soldes[a] ?? 0) ? b : a);
  }

  /// Frais enregistrés avec l'opération.
  int fraisDe(Operation operation) =>
      -groupeDe(operation)
          .where((o) => o.type == TypeOperation.frais)
          .fold(0, (total, o) => total + o.montant);

  Future<Operation> noterSoldeDepart({
    required int montant,
    required DateTime date,
    String? numero,
    Operation? remplace,
    String? motifCorrection,
  }) async => _enregistrer(
    [
      _nouvelle(
        TypeOperation.soldeDepart,
        montant: _positif(montant),
        date: date,
        numero: numero,
      ),
    ],
    remplace: remplace,
    motifCorrection: motifCorrection,
  );

  /// Cotisation d'un membre, ou participation à la cagnotte [cagnotteId], que
  /// peut aussi donner une personne hors de la famille, [tiers].
  /// [retenirNumero] ajoute ce numéro à la fiche du membre.
  Future<Operation> recevoir({
    String? membreId,
    String? tiers,
    String? cagnotteId,
    required int montant,
    required DateTime date,
    String? numero,
    String? reference,
    String? origine,
    String? retenirNumero,
    Operation? remplace,
    String? motifCorrection,
  }) async {
    if (membreId == null &&
        (cagnotteId == null || (tiers ?? '').trim().isEmpty)) {
      throw const Regle('Indique qui a payé.');
    }
    return _enregistrer(
      [
        _nouvelle(
          cagnotteId == null
              ? TypeOperation.cotisation
              : TypeOperation.contribution,
          montant: _positif(montant),
          date: date,
          numero: numero,
          membreId: membreId,
          cagnotteId: cagnotteId,
          tiers: membreId == null ? tiers : null,
          reference: reference,
          origine: origine,
        ),
      ],
      remplace: remplace,
      motifCorrection: motifCorrection,
      retenir: retenirNumero == null || membreId == null
          ? null
          : (membreId, retenirNumero),
    );
  }

  Future<Operation> depenser({
    required int montant,
    required DateTime date,
    required String motif,
    int frais = 0,
    String? beneficiaire,
    String? numero,
    String? cagnotteId,
    Uint8List? photo,
    String? photoId,
    Operation? remplace,
    String? motifCorrection,
  }) async {
    if (motif.trim().isEmpty) throw const Regle('Indique le motif.');
    final nouvellePhoto = photo == null ? null : Photo(nouvelId(), photo);
    final lien = nouvelId();
    return _enregistrer(
      [
        _nouvelle(
          TypeOperation.depense,
          montant: -_positif(montant),
          date: date,
          numero: numero,
          cagnotteId: cagnotteId,
          tiers: beneficiaire,
          motif: motif,
          photoId: nouvellePhoto?.id ?? photoId,
          lien: lien,
        ),
        if (frais > 0)
          _nouvelle(
            TypeOperation.frais,
            montant: -frais,
            date: date,
            numero: numero,
            cagnotteId: cagnotteId,
            motif: 'Frais, $motif',
            lien: lien,
          ),
      ],
      remplace: remplace,
      motifCorrection: motifCorrection,
      photos: [?nouvellePhoto],
    );
  }

  /// Retrait d'argent en espèces, ou passage d'un numéro à un autre.
  Future<Operation> deplacer({
    required int montant,
    required DateTime date,
    required String? de,
    required String? vers,
    int frais = 0,
    Operation? remplace,
    String? motifCorrection,
  }) async {
    if (de == vers) throw const Regle('Choisis deux endroits différents.');
    final f = _registre.famille;
    final lien = nouvelId();
    final motif = 'De ${nommerPoche(f, de)} vers ${nommerPoche(f, vers)}';
    Operation partie(int signe, String? numero) => _nouvelle(
      TypeOperation.deplacement,
      montant: signe * _positif(montant),
      date: date,
      numero: numero,
      motif: motif,
      lien: lien,
    );
    return _enregistrer(
      [
        partie(-1, de),
        partie(1, vers),
        if (frais > 0)
          _nouvelle(
            TypeOperation.frais,
            montant: -frais,
            date: date,
            numero: de,
            motif: 'Frais de retrait ou de transfert',
            lien: lien,
          ),
      ],
      remplace: remplace,
      motifCorrection: motifCorrection,
    );
  }

  /// Annule une opération, et celles qui ont été enregistrées avec elle.
  Future<void> annuler(Operation operation, String motif) async {
    _registre.exiger(Droit.tenirCaisse);
    if (operation.type == TypeOperation.transfert) {
      throw const Regle('Rouvre la cagnotte pour annuler sa clôture.');
    }
    _verifierOuverte(operation.cagnotteId);
    await _registre.ecrire(
      Changement(
        famille: _registre.famille,
        corrections: corriger(operation, motif),
      ),
      ['Annulé : ${decrire(operation)}. Motif : ${motif.trim()}'],
    );
  }

  /// Opérations encore valables enregistrées avec celle-ci, elle comprise.
  List<Operation> groupeDe(Operation operation) => operation.lien == null
      ? [operation]
      : [
          for (final o in _donnees.actives)
            if (o.lien == operation.lien) o,
        ];

  void _verifierOuverte(String? cagnotteId) {
    if (cagnotteId != null && !_donnees.cagnotte(cagnotteId).ouverte) {
      throw const Regle('Cette cagnotte est close. Rouvre-la d’abord.');
    }
  }

  /// Corrections du groupe de l'opération, à écrire dans un changement.
  List<Correction> corriger(
    Operation operation,
    String motif, {
    String? remplaceePar,
  }) {
    if (motif.trim().isEmpty) {
      throw const Regle('Indique le motif de la correction.');
    }
    if (_donnees.corrections.containsKey(operation.id)) {
      throw const Regle('Cette opération a déjà été corrigée.');
    }
    return [
      for (final o in groupeDe(operation))
        Correction(
          operationId: o.id,
          remplaceePar: remplaceePar,
          motif: motif.trim(),
          auteur: _registre.acteur.nom,
          quand: _registre.maintenant(),
        ),
    ];
  }

  int _positif(int montant) {
    if (montant <= 0) throw const Regle('Le montant doit dépasser 0 F.');
    return montant;
  }

  Operation _nouvelle(
    TypeOperation type, {
    required int montant,
    required DateTime date,
    String? numero,
    String? membreId,
    String? cagnotteId,
    String? tiers,
    String? motif,
    String? reference,
    String? origine,
    String? photoId,
    String? lien,
  }) {
    String? propre(String? texte) {
      final t = texte?.trim() ?? '';
      return t.isEmpty ? null : t;
    }

    return Operation(
      id: nouvelId(),
      type: type,
      montant: montant,
      date: date,
      numero: numero,
      membreId: membreId,
      cagnotteId: cagnotteId,
      tiers: propre(tiers),
      motif: propre(motif),
      reference: propre(reference)?.toUpperCase(),
      origine: propre(origine),
      photoId: photoId,
      lien: lien,
      auteur: _registre.acteur.nom,
      creeLe: _registre.maintenant(),
    );
  }

  Future<Operation> _enregistrer(
    List<Operation> operations, {
    Operation? remplace,
    String? motifCorrection,
    (String, String)? retenir,
    List<Photo> photos = const [],
  }) async {
    _registre.exiger(Droit.tenirCaisse);
    final principale = operations.first;
    _verifierOuverte(principale.cagnotteId);
    _verifierOuverte(remplace?.cagnotteId);
    if (principale.date.isAfter(_registre.aujourdhui)) {
      throw const Regle('La date est dans le futur.');
    }
    final groupe = remplace == null ? const <Operation>[] : groupeDe(remplace);
    if (principale.reference case final reference?) {
      // Par identifiant : les données ont pu être relues depuis l'ouverture de
      // la page.
      final corrigees = {for (final o in groupe) o.id};
      final connue = _donnees.actives.any(
        (o) => o.reference == reference && !corrigees.contains(o.id),
      );
      if (connue) {
        throw Regle('La référence $reference est déjà enregistrée.');
      }
    }

    var famille = _registre.famille;
    final notes = [
      if (remplace == null)
        decrire(principale)
      else
        'Corrigé : ${decrire(remplace)} devient ${decrire(principale)}. '
            'Motif : ${motifCorrection!.trim()}',
    ];
    if (retenir case (final membreId, final numero)?) {
      final membre = famille.membre(membreId);
      if (!membre.numeros.any((n) => n.valeur == numero)) {
        famille = famille.copie(
          membres: [
            for (final m in famille.membres)
              m.id == membreId
                  ? m.copie(numeros: [...m.numeros, Numero(numero)])
                  : m,
          ],
        );
        notes.add('${membre.nom}, numéro ajouté : ${afficherNumero(numero)}');
      }
    }
    await _registre.ecrire(
      Changement(
        famille: famille,
        photos: photos,
        operations: operations,
        corrections: remplace == null
            ? const []
            : corriger(
                remplace,
                motifCorrection ?? '',
                remplaceePar: principale.id,
              ),
      ),
      notes,
    );
    return principale;
  }

  /// `Cotisation, Boukary, 10 000 F, Espèces`.
  String decrire(Operation o) {
    final f = _registre.famille;
    final cagnotte = o.cagnotteId == null
        ? null
        : _donnees.cagnotte(o.cagnotteId!).titre;
    return [
      if (o.type == TypeOperation.deplacement) o.motif! else o.type.titre,
      if (o.membreId != null) f.membre(o.membreId!).nom else ?o.tiers,
      if (o.type == TypeOperation.depense) o.motif!,
      if (cagnotte != null) 'cagnotte « $cagnotte »',
      afficherMontant(o.montant.abs()),
      if (o.type != TypeOperation.deplacement) nommerPoche(f, o.numero),
    ].join(', ');
  }
}
