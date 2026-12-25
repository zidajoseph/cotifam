/// Type d'événement. Les prédéfinis existent dans toutes les familles, qui
/// peuvent les renommer, les masquer et en ajouter.
class Evenement {
  const Evenement({required this.id, required this.nom, this.masque = false});

  final String id;
  final String nom;
  final bool masque;
}

/// Les identifiants sont écrits dans la base : ne pas les renommer.
const evenementsPredefinis = [
  Evenement(id: 'mariage', nom: 'Mariage'),
  Evenement(id: 'dot', nom: 'Dot'),
  Evenement(id: 'naissance', nom: 'Naissance ou baptême'),
  Evenement(id: 'deces', nom: 'Décès'),
  Evenement(id: 'maladie', nom: 'Maladie'),
  Evenement(id: 'scolarite', nom: 'Scolarité'),
  Evenement(id: 'fete', nom: 'Fête'),
  Evenement(id: 'voyage', nom: 'Voyage ou pèlerinage'),
  Evenement(id: 'travaux', nom: 'Travaux'),
  Evenement(id: 'urgence', nom: 'Aide d’urgence'),
];

/// Les noms sont écrits dans la base : ne pas les renommer.
enum Participation {
  libre('Libre'),
  fixe('Le même montant pour tous'),
  paliers('Par palier');

  const Participation(this.titre);

  final String titre;
}

/// Collecte pour un événement, comptée à part de la caisse commune.
class Cagnotte {
  const Cagnotte({
    required this.id,
    required this.titre,
    required this.evenementId,
    required this.creeLe,
    this.membreId,
    this.personne,
    this.objectif,
    this.limite,
    this.participation = Participation.libre,
    this.montants = const {},
    this.participants = const {},
    this.closeLe,
  });

  final String id;
  final String titre;
  final String evenementId;
  final DateTime creeLe;

  /// Personne concernée, si elle est membre de la famille.
  final String? membreId;

  /// Son nom, si elle n'est pas membre.
  final String? personne;
  final int? objectif;
  final DateTime? limite;
  final Participation participation;

  /// Montant demandé par palier. Une seule valeur, `A`, si c'est le même pour
  /// tous. Vide si la participation est libre.
  final Map<String, int> montants;

  /// Montant demandé à chaque participant, `null` s'il est libre.
  final Map<String, int?> participants;
  final DateTime? closeLe;

  bool get ouverte => closeLe == null;

  Cagnotte fermee(DateTime? quand) => Cagnotte(
    id: id,
    titre: titre,
    evenementId: evenementId,
    creeLe: creeLe,
    membreId: membreId,
    personne: personne,
    objectif: objectif,
    limite: limite,
    participation: participation,
    montants: montants,
    participants: participants,
    closeLe: quand,
  );
}
