import '../cagnottes/bilan_cagnotte.dart';
import '../cotisations/bilan.dart';
import '../cotisations/calculs.dart';
import '../dates.dart';
import '../famille/modeles.dart';
import '../famille/telephone.dart';

Uri lienWhatsapp(String numero, String texte) => Uri(
  scheme: 'https',
  host: 'wa.me',
  path: numero.startsWith('+') ? numero.substring(1) : '226$numero',
  // Uri encode l'espace par « + », que WhatsApp montrerait tel quel.
  query: 'text=${Uri.encodeComponent(texte)}',
);

/// Dans un message, les espaces insécables gênent la copie des montants.
String _propre(String texte) => texte.replaceAll('\u00a0', ' ');

/// `au 76 00 00 01 (Orange Money) ou au 70 00 00 01 (Moov Money)`, ou `null`.
String? depots(Famille f) {
  final numeros = [
    for (final n in f.tresorier?.numeros ?? const <Numero>[])
      if (n.service != null) 'au ${afficherNumero(n.valeur)} (${n.service})',
  ];
  return numeros.isEmpty ? null : numeros.join(' ou ');
}

String _envoyer(Famille f) => switch (depots(f)) {
  final ou? => 'Tu peux envoyer $ou, au nom ${avecDe(f.tresorier!.nom)}.',
  null when f.tresorier != null => 'Tu peux voir avec ${f.tresorier!.nom}.',
  _ => '',
};

String _assembler(List<String> phrases) =>
    _propre(phrases.where((p) => p.isNotEmpty).join('\n'));

/// Rappel de cotisation, à envoyer à une seule personne.
String rappelCotisation(Famille f, Membre m, Compte compte) {
  final dues = [
    for (final l in compte.lignes)
      if (l.reste > 0) l,
  ];
  final limite = dues.lastOrNull?.periode?.limite;
  return _assembler([
    'Bonjour ${m.prenom},',
    'Pour la cotisation de la famille ${f.nom}, il reste '
        '${afficherMontant(compte.reste)} à payer.',
    if (dues.length > 1)
      for (final l in dues)
        '- ${l.periode?.nom ?? 'avant ${afficherMois(f.premierMois)}'} : '
            '${afficherMontant(l.reste)}',
    if (dues.length == 1 && dues.single.periode != null)
      'C’est pour ${dues.single.periode!.nom}.',
    if (compte.retard == 0 && limite != null)
      'Date limite : ${afficherJour(limite)}.',
    _envoyer(f),
    'Merci !',
  ]);
}

/// Invitation à participer à une cagnotte.
String rappelCagnotte(Famille f, LigneParticipant p, BilanCagnotte bilan) {
  final c = bilan.cagnotte;
  return _assembler([
    'Bonjour ${p.membre.prenom},',
    'La famille ${f.nom} se cotise : ${c.titre}.',
    if (p.attendu != null)
      p.paye == 0
          ? 'Ta participation : ${afficherMontant(p.attendu!)}.'
          : 'Il reste ${afficherMontant(p.reste)} pour ta participation.'
    else
      'La participation est libre.',
    if (c.limite != null) 'Date limite : ${afficherJour(c.limite!)}.',
    _envoyer(f),
    'Merci !',
  ]);
}

/// Message pour le groupe, sans aucun nom de retardataire.
String messageGroupe(Famille f, Bilan bilan) {
  final p = bilan.periode;
  final ou = depots(f);
  return _assembler([
    'Famille ${f.nom}',
    if (p != null) ...[
      'Cotisation : ${p.nom}.',
      bilan.reste == 0
          ? 'Tout le monde est à jour. Merci à tous !'
          : '${bilan.enRegle} sur ${bilan.cotisants} à jour. Merci !',
      if (bilan.reste > 0)
        bilan.jour.isAfter(p.limite)
            ? 'La date limite était le ${afficherJour(p.limite)}. Chacun peut '
                  'encore envoyer sa cotisation.'
            : 'Date limite : ${afficherJour(p.limite)}.',
    ],
    if (bilan.reste > 0 && ou != null)
      'Envoyer $ou, au nom ${avecDe(f.tresorier!.nom)}.',
  ]);
}
