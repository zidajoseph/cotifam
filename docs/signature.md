# Clé de signature Android

Android n'accepte une mise à jour que si elle porte la même signature que la version installée. La clé se crée une seule fois. Elle ne va jamais dans le dépôt, qui est public.

**À garder en lieu sûr, à deux endroits : le fichier `cotifam.jks` et son mot de passe.** Sans eux, les téléphones refuseront les mises à jour.

## 1. Créer la clé

Il faut un ordinateur avec Java (il est fourni avec Android Studio), ou [Google Cloud Shell](https://shell.cloud.google.com), qui s'ouvre dans un navigateur.

```bash
keytool -genkeypair -keystore cotifam.jks -alias cotifam -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=Cotifam"
```

La commande demande un mot de passe, deux fois. Choisis-le long, et note-le.

## 2. La transformer en texte

Linux ou Cloud Shell :

```bash
base64 -w0 cotifam.jks > cotifam.txt
```

macOS :

```bash
base64 -i cotifam.jks -o cotifam.txt
```

Windows (PowerShell) :

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$PWD\cotifam.jks")) | Set-Content cotifam.txt
```

## 3. L'enregistrer sur GitHub

Dans le dépôt : **Settings**, **Secrets and variables**, **Actions**, **New repository secret**. Deux secrets :

| Nom | Valeur |
|---|---|
| `ANDROID_CLE_BASE64` | tout le contenu de `cotifam.txt` |
| `ANDROID_CLE_MOT_DE_PASSE` | le mot de passe choisi |

Supprime ensuite `cotifam.txt`. Dans Cloud Shell, télécharge d'abord `cotifam.jks`.

## 4. Vérifier

L'APK suivant est signé avec cette clé, et GitHub affiche son empreinte dans le résumé de l'exécution. Cette empreinte, publique, est ensuite notée dans `mobile/android/empreinte-cle.txt` : si la clé changeait par erreur, la construction échouerait.

Le premier APK signé ainsi demande une dernière désinstallation. Fais une sauvegarde avant, et restaure-la après. Les suivants s'installent par-dessus.
