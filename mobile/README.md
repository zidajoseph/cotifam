# Application mobile Cotifam

Application Flutter, Android d'abord, iPhone ensuite. La version de Flutter à utiliser est indiquée dans `../.github/scripts/installer-flutter.sh`.

Depuis ce dossier :

```bash
flutter pub get
flutter run
```

Avant d'envoyer du code :

```bash
dart format .
flutter analyze
flutter test
```

`integration_test/` contient le parcours que GitHub lance sur des téléphones Android simulés, avec `../.github/scripts/essai-android.sh`. Les captures d'écran et les mesures sont jointes à chaque exécution de **Essai sur Android**.
