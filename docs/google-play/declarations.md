# Déclarations et étapes dans la Play Console

Réponses proposées pour la première version, d'après le code. **La personne qui a le compte les relit et les valide : elles l'engagent.** À revoir si l'application change, surtout le jour où elle enverra des données à un serveur.

## Avant de commencer

- [ ] Créer l'adresse e-mail dédiée à Cotifam
- [ ] La mettre, avec le nom d'éditeur, dans [la politique de confidentialité](../confidentialite.md) et dans [la fiche](fiche.md)
- [ ] Fusionner sur `main` : l'adresse de la politique n'existe qu'à partir de là
- [ ] Enregistrer la [clé de signature](../signature.md)
- [ ] Construire la version au format AAB (étape suivante du projet)

## Contenu de l'application

| Formulaire | Réponse proposée | Pourquoi |
|---|---|---|
| Accès à l'application | Tout est accessible sans identifiant | Les codes d'accès sont facultatifs et créés sur le téléphone |
| Annonces | Non | Aucune publicité |
| Public cible | 18 ans et plus | Gestion d'une caisse par des adultes |
| Application d'actualités, de santé ou gouvernementale | Non | |
| Fonctions financières | Aucune | Cotifam note des montants. Elle ne garde, ne transfère et ne prête pas d'argent, et ne se connecte à aucune banque |
| Identifiant publicitaire | Non | Autorisation absente |

## Classification du contenu

Catégorie « Utilitaire, productivité, communication ou autre ». Violence, sexualité, langage grossier, drogues, jeux d'argent : non. Échange entre utilisateurs ou partage de position dans l'application : non. Achats : non.

## Sécurité des données

| Question | Réponse proposée |
|---|---|
| L'application collecte ou partage-t-elle des données ? | Non |

Google appelle « collecte » l'envoi de données hors du téléphone. Cotifam n'a pas l'autorisation d'accéder à Internet. Les images, rappels et sauvegardes partent par une autre application, sur une action de l'utilisateur qui voit où ils vont : ce n'est pas un « partage » au sens du formulaire.

## Autorisations de l'APK

| Autorisation | Usage |
|---|---|
| `POST_NOTIFICATIONS` | Prévenir avant et après une date limite, si la personne l'active |
| `RECEIVE_BOOT_COMPLETED` | Garder ces notifications après un redémarrage |
| `VIBRATE` | Vibration de ces notifications |

## Étapes

1. **Créer une application** : nom de la fiche, français, application, gratuite. Ce choix est définitif dans un sens : une application publiée gratuite ne peut pas devenir payante.
2. Remplir les formulaires ci-dessus, puis la [fiche](fiche.md).
3. **Tests internes** : construire l'AAB (ci-dessous), l'envoyer et ajouter les adresses e-mail des testeurs, jusqu'à 100.
4. Laisser Google créer la clé de distribution. Celle du projet sert alors de clé d'envoi, et Google peut la remplacer si elle est perdue. En contrepartie, passer de l'APK de test à la version Google Play demande une sauvegarde, une désinstallation et une restauration, une seule fois.
5. Essai par la famille pilote, puis demande de mise en production.

### Construire l'AAB

Il faut d'abord la [clé de signature](../signature.md), et une fusion dans `main`.

1. Vérifier la version dans `mobile/pubspec.yaml`, par exemple `1.0.0+1`. Elle augmente à chaque envoi : `1.0.1`, `1.0.2`…
2. Sur GitHub, **Releases**, **Draft a new release**, **Choose a tag** : écrire `v1.0.0`, choisir **Create new tag**, puis **Publish release**.
3. Dans **Actions**, **Fichier Google Play**, ouvrir l'exécution `v1.0.0`. Le fichier `cotifam-1.0.0.aab` est en bas de la page, pendant 90 jours.

GitHub relit l'identifiant, la version, les autorisations et l'empreinte de la clé. Sans clé, la construction s'arrête et le dit. Rien n'est envoyé à Google : le dépôt dans la Play Console se fait à la main.

La règle des 12 testeurs pendant 14 jours vise les [comptes personnels créés après le 13 novembre 2023](https://support.google.com/googleplay/android-developer/answer/14151465?hl=fr). La Play Console indique si elle s'applique.

## Sources

- [Images de la fiche](https://support.google.com/googleplay/android-developer/answer/9866151?hl=fr)
- [Sécurité des données](https://support.google.com/googleplay/android-developer/answer/10787469?hl=fr)
- [Fonctions financières](https://support.google.com/googleplay/android-developer/answer/13849271?hl=fr)
- [Politique relative aux données utilisateur](https://support.google.com/googleplay/android-developer/answer/10144311?hl=fr)
- [Niveau d'API cible](https://support.google.com/googleplay/android-developer/answer/11926878?hl=fr) : Android 16 (36), déjà respecté
