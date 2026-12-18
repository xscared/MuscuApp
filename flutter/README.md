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
- Lecture vidéo dans l'app (`video_player`) : les vidéos silhouette
  sont déjà dans `assets/videos/`.
- Persistance locale + import du backup JSON Kotlin.
- Modèles de séances (templates), PR automatiques, paramètres/alarme.

## Tests
```bash
flutter analyze
flutter test
flutter build web
```
## Design (v3, 18/12/2026)
Noir vrai / blanc + accent volt, éditorial sportif.
Visuels : silhouettes pictogramme technique sans visage, façon dessin
catalogue (machine en lignes sobres, point volt sur le muscle ciblé),
aucune photo réaliste. Bibliothèque de 45 exercices par catégorie
(`assets/catalogue.json`), image + vidéo boucle 4 s par exercice
(`assets/silhouettes/`, `assets/videos/`).
Programme Haut 1 / Bas 1 / Haut 2 / Bas 2 intégré (mar/mer/ven/sam).
Les poids/reps personnels vivent dans `assets/programme_perso.json`,
fichier local non versionné dans le dépôt public : le déposer dans
`flutter/assets/` pour retrouver ses charges.
Les binaires ne passent pas par le connecteur GitHub MCP : récupérer
l'archive assets fournie, la dézipper dans `flutter/`, puis
`git add flutter/assets && git commit && git push` depuis le PC.

## Timer de repos
- Terminer une série lance le repos par défaut (1:30, modifiable dans Réglages, ex. 2:00).
- Boutons presets pendant la séance (1:00, 2:00, 3:00 d'origine) + bouton Perso (durée libre).
- Chaque preset est modifiable dans Réglages (ex. 1:00 → 0:30) ; réglages persistés (shared_preferences).
- Android : notification persistante avec compte à rebours en arrière-plan + vibration à la fin ; bulle flottante dans l'app. Autoriser les notifications à la première demande. La bulle système par-dessus les autres applis demande la permission Android « afficher par-dessus les autres applis ».

## Release 0.1.0-alpha + import/export JSON (18/12/2026)
- APK téléchargeable : GitHub Release `v0.1.0-alpha`, buildée par
  `.github/workflows/release-apk.yml` à chaque push sur
  `migration/flutter` (silhouettes/vidéos/icône régénérés en CI,
  aucun poids personnel embarqué, signature debug alpha).
- Réglages → **Exporter mes programmes** : JSON partageable
  (`muscuappFormat: 1`, squelette compatible backup v2 + slugs).
- Réglages → **Importer un programme** : backup ancienne app
  `version: 2` accepté tel quel (alias d'exercices, échauffements,
  jours préférés, lb→kg), aperçu puis Remplacer/Ajouter.
  État complet persisté en local (`etat_v1`).
- Vidéos silhouette lues en boucle sur les fiches (`video_player`).
