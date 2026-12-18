# MuscuApp — version Flutter

Migration de l'application Android Kotlin vers Flutter, sur la branche
`migration/flutter`. Le code Kotlin d'origine reste intact à la racine du
repo ; tout le nouveau code vit dans ce dossier `flutter/`.

## Pourquoi Flutter ?
- Un seul code pour Android, iOS et le web.
- On code dans **VS Code** (plus besoin d'Android Studio au quotidien).
- **Hot reload** : l'interface se met à jour en direct pendant qu'on code.
- Aperçu web défilable pour tester le design sans téléphone.

## Lancer sur ton PC (VS Code)
1. Installe Flutter : https://docs.flutter.dev/get-started/install
2. Installe l'extension **Flutter** dans VS Code.
3. Ouvre ce dossier `flutter/` dans VS Code.
4. Dans un terminal :
   ```bash
   flutter pub get
   flutter run -d chrome   # aperçu web dans le navigateur
   # ou, téléphone branché / émulateur :
   flutter run
   ```
5. Modifie `lib/main.dart`, sauvegarde : l'interface se recharge toute seule.

## Ce qui est migré
- Accueil avec suggestion du jour et historique des séances.
- Bibliothèque d'exercices par catégorie (Pectoraux, Dos, Jambes, Épaules,
  Bras, Abdos) avec **illustration vectorielle de la machine** et emplacement
  **vidéo de démonstration** sur chaque fiche (à brancher : `video_player`).
- Séance en direct : séries d'échauffement, poids/reps, favoris,
  **timer de repos** calculé par horodatage (reste juste en arrière-plan,
  comme le correctif Kotlin du 17/12).
- Calendrier mensuel des séances.
- Statistiques : nombre de séances/exercices, répartition musculaire.
- Nouveau thème : fond clair, indigo + menthe (remplace le noir/orange).

## À brancher ensuite
- Persistance locale (drift/SQLite ou Hive) + import de la sauvegarde JSON
  de la version Kotlin.
- Notifications + vibration de fin de repos sur mobile
  (`flutter_local_notifications`).
- Vidéos d'exercices (fichiers ou YouTube) et vraies illustrations.
- Modèles de séances (templates), PR automatiques, paramètres/alarme.

## Tests
```bash
flutter analyze
flutter test
flutter build web
```
