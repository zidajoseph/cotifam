# Fiche Google Play

Textes à copier dans la Play Console, **Développer sa présence**, **Fiche principale du Play Store**. Langue : français (France).

| Champ | Valeur |
|---|---|
| Type | Application, gratuite |
| Catégorie | Finance |
| Icône | `icone-512.png` |
| Bannière | `banniere.png` |
| Captures pour téléphone | `captures/avec-phrases/`, dans l'ordre des numéros. Les mêmes écrans, seuls, sont dans `captures/` |
| Politique de confidentialité | `https://github.com/zidajoseph/cotifam/blob/main/docs/confidentialite.md` |
| E-mail de contact | **À COMPLÉTER** |

## Nom (30 caractères au plus)

```text
Cotifam : cotisation familiale
```

## Description courte (80 caractères au plus)

```text
Cotisations, dépenses et cagnottes de la famille, claires pour tout le monde.
```

## Description complète (4 000 caractères au plus)

```text
Cotifam aide la personne qui garde la caisse de la famille. Qui a payé ? Combien reste-t-il ? Où est l’argent ? La réponse est sur l’écran d’accueil.

Cotifam complète le groupe WhatsApp de la famille, sans le remplacer.

COTISATIONS
• Tous les mois, tous les 3, 6 ou 12 mois
• Le même montant pour tous, ou des paliers selon les moyens de chacun
• Avances, retards et dispenses calculés tout seuls

PAIEMENTS
• En espèces ou par Mobile Money
• Colle le SMS de dépôt : le montant, le nom et la date se remplissent. Vérifie, puis enregistre
• Pour un parent à l’étranger, note aussi le montant dans sa devise
• Partage un reçu, avec ou sans le nom

DÉPENSES
• Motif, bénéficiaire, frais et photo du justificatif
• Solde de chaque numéro de dépôt et des espèces

CAGNOTTES
• Mariage, baptême, décès, maladie, scolarité, fête : chaque événement a sa cagnotte
• L’argent est compté à part de la caisse commune
• À la fin, le reste va à la personne ou à la caisse

RAPPELS ET PARTAGES
• Un message personnel déjà écrit pour chaque retardataire, à envoyer par WhatsApp
• Une image pour le groupe, sans le nom des personnes en retard
• Une image détaillée ou un PDF pour les responsables

CONFIANCE
• Une erreur se corrige avec un motif, et l’ancienne ligne reste visible
• L’historique montre qui a fait quoi, et quand
• Des codes d’accès, si plusieurs personnes utilisent le même téléphone

TES DONNÉES RESTENT CHEZ TOI
• Pas de compte à créer, pas de publicité
• Tout est enregistré sur ton téléphone, et l’application fonctionne sans connexion
• Une sauvegarde, protégée par un mot de passe si tu veux, à garder où tu veux

Cotifam ne garde pas d’argent et n’en transfère pas. L’argent passe par vos moyens habituels, et l’application tient les comptes.

Cotifam n’est liée ni à WhatsApp ni à un opérateur de Mobile Money.
```

## Nouveautés de la première version (500 caractères au plus)

```text
Première version de Cotifam : cotisations, paiements, dépenses, cagnottes, reçus, rappels et sauvegarde.
```

## Refaire les images

Après un changement d'écran ou d'icône, depuis `mobile/` :

```bash
flutter test --update-goldens outils/captures_test.dart
```

```bash
python3 outils/images.py
```

La famille, les numéros et le SMS des captures sont inventés.
