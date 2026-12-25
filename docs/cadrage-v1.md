# Cadrage de la première version

État au 25 décembre 2026.

## Principes

- Premier pays : Burkina Faso. Devise de la caisse : FCFA (XOF).
- Application mobile pour l'administrateur, le trésorier et les membres.
- Première version sans serveur : les données restent sur le téléphone de la personne qui gère la famille.
- Cotifam ne détient jamais d'argent. La famille choisit une personne qui garde les fonds et donne ses numéros de dépôt.
- La famille continue d'échanger sur WhatsApp. Cotifam prépare les messages et les images, une personne les envoie.

## Données en local

La première version fonctionne sans serveur et sans connexion.

- Aucun compte n'est obligatoire. Un compte facultatif pourra être créé dans l'application, avec un contrôle fait sur le téléphone.
- Un serveur viendra plus tard. Les données portent déjà des identifiants uniques et l'application passe par une interface de stockage remplaçable.

Conséquences, tant qu'il n'y a pas de serveur :

- Un seul téléphone tient la caisse. Un autre téléphone ne voit pas ses données.
- La famille est informée par les images, PDF, rappels et reçus partagés sur WhatsApp.
- Attendent le serveur : le lien de visite, la vue des membres sur leur propre téléphone, leurs déclarations de paiement et les rappels reçus dans leur application.
- La perte du téléphone fait perdre les données, d'où la sauvegarde ci-dessous.

### Sauvegarde

- Un seul fichier contient toute la famille et son historique. Il part par le menu de partage, par exemple vers Google Drive.
- Un mot de passe facultatif chiffre le fichier. Perdu, il ne se retrouve pas.
- La restauration montre d'abord la famille, la date et le nombre de membres. Un fichier abîmé ou trop récent est refusé, et les données en place ne changent pas.
- Une restauration est inscrite dans l'historique.
- Cotifam rappelle de sauvegarder si la famille ne l'a jamais été, ou si des données ont changé et que la dernière sauvegarde a plus de 7 jours.
- La copie automatique d'Android est désactivée : les données ne quittent le téléphone que sur décision de la personne.

## Décisions validées

Certaines de ces décisions attendent le serveur, comme indiqué plus haut.

| Sujet | Décision |
|---|---|
| Rappels | Automatiques dans l'application. L'administrateur ou le trésorier peut les partager sur WhatsApp. |
| Rappel personnalisé | Un message déjà rédigé par membre en retard, pour ne pas écrire à chacun à la main. |
| Membres sans compte | Le trésorier les gère. Ils consultent la caisse par le lien de visite. |
| Cotisations | Mensuelles, avec le même montant pour tous par défaut. La famille peut activer des paliers (A, B, C), attribués à chacun sans demander de salaire. |
| Rythme | Tous les 1, 3, 6 ou 12 mois. Le montant est celui de la période entière. L'échéance est le jour choisi du dernier mois, sinon son dernier jour. |
| Cagnottes | Comptées à part de la caisse commune, avec une liste d'événements que la famille peut compléter. À la clôture, le reste est remis à la personne concernée ou versé dans la caisse. |
| Utilisateurs | Facultatifs. Plusieurs personnes peuvent partager le téléphone, chacune avec son code et ses droits. |
| Tableau partagé | Deux versions : groupe (totaux, sans noms) et responsables (détail par membre). Image ou PDF. |
| Historique | Une opération se corrige, elle ne se supprime pas. L'auteur et la date restent visibles. |
| Déclaration | Le membre déclare avec une capture, le trésorier confirme, le reçu est créé. |
| Reçu | Conservé dans l'application, partage facultatif. Une version anonyme, sans nom ni montant, peut signaler un paiement au groupe. |
| Cas réels | Solde de départ, paiement partiel ou en avance, dispense temporaire, départ d'un membre, changement de trésorier. |
| Diaspora | Un membre peut payer dans une autre devise. Le montant reçu en FCFA compte, celui d'origine est noté à côté. |
| Dépenses | Toutes les sorties d'argent sont suivies, avec photo du justificatif. |
| Numéros de dépôt | La personne qui garde les fonds peut avoir plusieurs numéros, chacun lié à un service (Orange Money, Moov Money, etc.). L'argent est suivi par numéro et en espèces. Ils figurent tous dans l'application, les rappels et le lien de visite. |
| Numéros des membres | Chaque membre a une fiche avec un ou plusieurs numéros, visibles par toute la famille dans l'application. |
| Rôles | Administrateur, trésorier, membre. |

## Règles de calcul

- Le montant dû est figé au début de chaque période. Tant qu'aucun paiement n'existe, changer la cotisation refait les périodes. Ensuite, le changement vaut à partir de la période suivante, ou dès la période en cours pour les montants, au choix.
- Un paiement solde d'abord la période la plus ancienne. Le surplus est une avance.
- Un membre est en retard le lendemain de l'échéance.
- Un nouveau membre cotise à partir de la période choisie. Un membre parti ne doit rien de nouveau.
- Retard ou avance d'avant Cotifam : noté sur la fiche, sans changer le solde de la caisse.
- Les soldes sont toujours calculés à partir des opérations. Un retrait ou un transfert déplace l'argent ; seuls les frais sortent de la caisse.
- Une cagnotte a son propre solde. Son argent peut être sur les mêmes numéros que la caisse commune : l'accueil montre le total de chaque endroit.
- À la clôture d'une cagnotte, son solde revient à zéro. Si elle a trop dépensé, la caisse commune couvre le manque. La rouvrir annule ce qui a été fait du reste.
- Corriger ou annuler demande un motif. L'ancienne opération reste visible et ne compte plus.

## Partages et rappels

- Cotifam ouvre la conversation WhatsApp avec le message écrit, une personne l'envoie. L'application ne sait pas si le message est parti.
- Le message et l'image du groupe ne nomment personne en retard. L'image des responsables donne le détail.
- Les notifications sont facultatives et propres à chaque téléphone : 3 jours avant la date limite, puis le lendemain s'il reste des paiements. Elles couvrent aussi les cagnottes. Une restauration les désactive, il faut les réactiver.

## Codes d'accès sur un téléphone partagé

- Facultatif : sans aucun code, l'application s'ouvre directement et tout est permis.
- Le premier code est celui d'un administrateur. Un code de secours s'affiche alors une seule fois. Il ne sert qu'une fois, puis un autre le remplace.
- Les droits viennent du rôle du membre : administrateur, trésorier, les deux, ou consultation seule. Chaque action les vérifie, pas seulement les boutons.
- L'application se verrouille après 3 minutes en arrière-plan, et après une restauration.
- Après 5 erreurs : attente de 30 secondes, doublée à chaque nouvelle erreur, jusqu'à une heure. Elle survit à un redémarrage.
- Limites : les données ne sont pas chiffrées sur le téléphone, et changer son horloge contourne l'attente. Le verrouillage du téléphone reste nécessaire.
- Sans aucun code d'administrateur ni code de secours, les données ne s'ouvrent plus, même depuis une sauvegarde faite avec ces codes.

## Confidentialité

La [politique](confidentialite.md) et la page « Confidentialité » de l'application disent la même chose. Un changement dans les données gardées ou partagées modifie les deux, ainsi que les [déclarations Google Play](google-play/declarations.md).

## Technique

- Application mobile en Flutter, dans `mobile/`. Android d'abord, iPhone ensuite avec le même code.
- Base SQLite sur le téléphone. L'historique, les opérations, leurs corrections et les photos y sont protégés contre la modification et l'effacement.
- Dépôt public sur GitHub. Aucun secret, vrai numéro ou SMS réel ne doit y figurer.
- GitHub Actions contrôle le format, le code et les tests à chaque envoi, puis construit un APK de test.
- Le dernier APK de test est publié sur la page « Releases », à une adresse fixe donnée dans le README.
- La clé de signature est dans les secrets GitHub, voir `docs/signature.md`. Elle permet d'installer une nouvelle version sans perdre les données.
- GitHub essaie aussi l'application sur Android 7 et Android 16 simulés, avant chaque fusion. Une panne du simulateur ne bloque pas la fusion.
- Une étiquette comme `v1.0.0` construit le fichier signé pour Google Play. L'envoi à Google et la mise en production restent manuels.

## Enregistrement par copie de SMS

1. Le trésorier copie le SMS de dépôt reçu et le colle dans Cotifam. L'application ne lit pas les SMS du téléphone.
2. Cotifam extrait le montant, le nom, le numéro, la date et la référence.
3. Le membre est retrouvé par son numéro, sinon par son nom. Si l'expéditeur est inconnu, le trésorier choisit le membre.
4. Si le numéro n'est lié à personne, Cotifam propose de le retenir pour le membre choisi.
5. Le trésorier indique sur lequel de ses numéros l'argent est arrivé.
6. Le trésorier vérifie, corrige si besoin, puis enregistre.

Règles proposées :

- Un numéro peut être partagé par plusieurs membres. Dans ce cas, le trésorier choisit la personne.
- Un numéro burkinabè compte 8 chiffres. Un numéro étranger se saisit avec son indicatif.
- Un membre peut exister sans numéro. Cotifam signale alors le numéro à ajouter.
- Une référence déjà enregistrée est refusée, pour éviter les doublons.
- Le solde du compte personnel, s'il figure dans le SMS, n'est pas conservé.
- Le SMS qui fait foi est celui reçu par le trésorier. Un SMS ou une capture envoyés par un membre restent une déclaration à confirmer.
- La saisie à la main reste possible, par exemple pour les espèces.

Les formats réels des SMS burkinabè restent à collecter. Celui de la maquette est inventé.

## Propositions à confirmer

- Les numéros des membres n'apparaissent pas sur le lien de visite, car celui-ci peut circuler hors de la famille.
- Tout ajout ou retrait d'un numéro de dépôt est inscrit dans l'historique et signalé à la famille, pour éviter les fraudes.
- Le lien de visite ne montre aucun nom de retardataire et peut être désactivé.

## Plus tard

- Votes pour approuver une dépense, double validation des retraits.
- Demandes d'aide et prêts familiaux avec échéancier.
- Bilan annuel en PDF ou en image.
- Paiement intégré, par un partenaire agréé et après avis juridique.

## Questions ouvertes

- Exemples réels de SMS de dépôt, anonymisés, pour chaque opérateur utilisé.
- Famille pilote.
- Licence du code, si d'autres doivent pouvoir le réutiliser.
