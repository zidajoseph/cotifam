# Plan de la première version

Suivi de toutes les fonctionnalités, dans l'ordre de réalisation. Une case cochée est codée, testée et livrée dans un APK de test. Les règles et leurs raisons sont dans le [cadrage](cadrage-v1.md).

| Étape | Contenu | État |
|---|---|---|
| 1 | Famille, sauvegarde, livraison | En cours : clé de signature et essai sur téléphone |
| 2 | Cotisations et paiements | Fait, sauf vrais formats de SMS et essai sur téléphone |
| 3 | Dépenses et tableau de bord | Fait, à essayer sur téléphone |
| 4 | Cagnottes par événement | Fait, à essayer sur téléphone |
| 5 | Partages et rappels | Fait, à essayer sur téléphone |
| 6 | Utilisateurs sur le téléphone | Fait, à essayer sur téléphone |
| 7 | Famille pilote et Google Play | En cours : tout est prêt, sauf la clé, le nom d'éditeur, l'e-mail et les essais réels |

## Étape 1. Famille et protection des données

**Famille**

- [x] Créer la famille sans compte ni connexion
- [x] Cotisation mensuelle, le même montant pour tous par défaut
- [x] Option « Cotisation par paliers », activable à la création ou plus tard
- [x] Membres : ajout, modification, départ, rôles
- [x] Plusieurs numéros par membre, espacés pendant la saisie et à l'affichage
- [x] Numéros de dépôt avec leur service
- [x] Historique que personne ne peut modifier ni effacer

**Protection**

- [x] Sauvegarde dans un fichier, avec mot de passe facultatif
- [x] Restauration avec aperçu et confirmation
- [x] Rappel de sauvegarde
- [x] APK de test à une adresse fixe
- [ ] Clé de signature dans les secrets GitHub ([guide](signature.md))
- [ ] Essai sur un vrai téléphone : partage, restauration, mise à jour sans désinstaller

## Étape 2. Cotisations et paiements

**2.1 Périodes et échéances**

- [x] Cotisation tous les 1, 3, 6 ou 12 mois. Mensuelle par défaut, avec un mois de départ
- [x] Échéance au jour choisi (1 à 28) du dernier mois de la période, sinon à son dernier jour
- [x] Montant dû figé au début de chaque période
- [x] Nouveau montant, palier ou rythme appliqué à la période suivante. Les montants peuvent aussi valoir dès la période en cours

**2.2 Paiements**

- [x] Saisie à la main : membre, montant, date, espèces ou numéro de dépôt, référence
- [x] La période la plus ancienne est soldée d'abord, le surplus devient une avance
- [x] Référence déjà enregistrée refusée
- [x] Correction avec motif, l'ancienne ligne reste visible
- [x] Autre devise : montant reçu en FCFA, montant d'origine noté à côté

**2.3 SMS collé**

- [x] Montant, nom, numéro, date et référence extraits du texte
- [x] Membre reconnu par son numéro, sinon par son nom. Choix à la main si plusieurs personnes conviennent
- [x] Numéro inconnu proposé à l'enregistrement
- [x] Vérification avant d'enregistrer. Le solde du compte personnel n'est pas gardé
- [ ] Vrais formats des opérateurs : exemples anonymisés à collecter

**2.4 Suivi**

- [x] État de chacun : à jour, partiel, en retard, en avance, dispensé
- [x] Fiche du membre : ce qu'il doit, ce qu'il a payé, période par période
- [x] Dispense temporaire avec motif
- [x] Reprise d'une caisse existante : solde de départ, retards et avances déjà connus

**2.5 Reçus**

- [x] Reçu nominatif et reçu anonyme sans montant, en image, partage facultatif

*Fini quand :* une famille test sur 6 mois, avec avance, retard, dispense et correction, donne les bons soldes.

## Étape 3. Dépenses et tableau de bord

- [x] Dépense : montant, motif, bénéficiaire, date, numéro utilisé
- [x] Photo du justificatif, incluse dans la sauvegarde
- [x] Frais de retrait, retrait en espèces et passage d'un numéro à l'autre
- [x] Avertissement si la dépense dépasse le solde
- [x] Correction avec motif
- [x] Accueil : solde, reçu et dépensé, à jour et en retard, dernières opérations
- [x] Solde de chaque numéro de dépôt et des espèces

*Fini quand :* le solde affiché est toujours égal à la somme des opérations.

## Étape 4. Cagnottes par événement

- [x] Événements prédéfinis : mariage, dot, naissance ou baptême, décès, maladie, scolarité, fête, voyage ou pèlerinage, travaux, aide d'urgence
- [x] Événements ajoutés, renommés ou masqués par la famille
- [x] Création : titre, personne concernée, objectif et date limite facultatifs, participants
- [x] Participation libre, à montant fixe ou par palier
- [x] Paiements à la main ou par SMS, contributeurs hors de la famille
- [x] Dépenses avec justificatif, comptées à part de la caisse commune
- [x] Progression, participants, relance de ceux qui restent
- [x] Clôture : reste remis à la personne ou versé dans la caisse, bilan à partager
- [x] Réouverture, notée dans l'historique

*Fini quand :* une cagnotte va de la création à la clôture sans fausser la caisse commune.

## Étape 5. Partages et rappels

- [x] Tableau pour le groupe, sans noms, en image ou PDF
- [x] Tableau pour les responsables, avec le détail par membre
- [x] Rappel personnel déjà rédigé : nom, montant, numéros de dépôt. Un appui ouvre la conversation WhatsApp
- [x] Message général pour le groupe, sans nom de retardataire
- [x] Notification à la personne qui garde la caisse, avant et après l'échéance

*Fini quand :* les images se lisent bien dans WhatsApp et chaque lien ouvre la bonne personne.

## Étape 6. Utilisateurs sur le téléphone

- [x] Facultatif : sans utilisateur créé, l'application s'ouvre directement
- [x] Un code par utilisateur, lié à un membre
- [x] Droits de l'administrateur, du trésorier et du membre, vérifiés aussi hors des écrans
- [x] L'historique indique l'utilisateur qui a agi
- [x] Verrouillage automatique, attente après plusieurs erreurs
- [x] Code oublié : remplacement par un administrateur, code de secours pour le dernier

| | Administrateur | Trésorier | Membre |
|---|---|---|---|
| Consulter | oui | oui | oui |
| Membres, rôles, cotisation | oui | non | non |
| Paiements, dépenses, cagnottes, reçus | non | oui | non |
| Partages, rappels, export | oui | oui | non |
| Restauration, utilisateurs | oui | non | non |

Une personne peut avoir les deux rôles.

*Fini quand :* chaque droit de ce tableau est vérifié par un test.

## Étape 7. Famille pilote et Google Play

- [x] Parcours complet essayé à chaque changement sur Android 7 et Android 16 simulés
- [x] Relecture complète du code, avec 60 membres sur 5 ans
- [ ] Essai sur un vrai téléphone, avec la [fiche d'essai](essai-pilote.md)
- [ ] Essai par une vraie famille pendant au moins une échéance, puis corrections
- [x] Icône, images et textes de la [fiche](google-play/fiche.md), [politique de confidentialité](confidentialite.md), [réponses aux formulaires](google-play/declarations.md)
- [ ] Nom d'éditeur et adresse e-mail dédiée, à compléter dans ces textes
- [x] [Guide d'utilisation](guide.md)
- [x] [Fichier AAB](google-play/declarations.md#construire-laab) construit et relu par GitHub, en essai non publiable
- [ ] Clé de signature, puis fichier signé et envoyé à la main en test interne
- [ ] Mise en production, déclenchée à la main

## Après la première version, avec un serveur

Lien de visite, application côté membre, déclaration de paiement, rappels reçus par les membres, plusieurs téléphones pour une même famille. Ensuite : votes, prêts, bilan annuel, iPhone.

## Contrôles à chaque étape

1. Format, analyse et tests, sur chaque envoi.
2. Mise à niveau testée depuis chaque ancienne version de la base, avec des données.
3. Parcours sur Android simulé, la plus ancienne version acceptée et une récente.
4. Petit écran, grands caractères et contraste vérifiés sur les nouveaux écrans.
5. Essai sur un vrai téléphone avant de fusionner.
