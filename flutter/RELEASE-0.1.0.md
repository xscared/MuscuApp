# MuscuApp 0.1.0-alpha — première release téléchargeable

Première version installable de la refonte Flutter (branche
`migration/flutter`, l'app Kotlin d'origine sur `main` est intacte).

## Installation (Android)

1. Télécharge `MuscuApp-0.1.0-alpha.apk` ci-dessous sur ton téléphone.
2. Ouvre le fichier ; Android demandera d'autoriser l'installation
   depuis cette source (navigateur / fichiers) : accepte.
3. Installe, ouvre MuscuApp, choisis ta langue.
4. Pour retrouver ton programme et tes charges : **Réglages
   (engrenage en haut) → Importer un programme** et choisis ton
   ancien backup `.json` (format v2 de l'ancienne app, accepté tel
   quel). Aperçu avant confirmation : Remplacer ou Ajouter.

APK signé avec la clé debug (alpha, pas de Play Store) : c'est
normal qu'Android affiche un avertissement de source inconnue.
Checksum SHA-256 dans `MuscuApp-0.1.0-alpha.apk.sha256`.
Aucune donnée personnelle n'est embarquée dans l'APK.

## Nouveautés

- Refonte noir/blanc/volt, silhouettes sans visage façon dessin
  technique, vidéos de mouvement en boucle sur chaque fiche.
- Accueil séance du jour, bouton **Commencer** central, réglages
  discrets en haut, choix de langue discret (FR/EN/ES/DE/IT).
- Bibliothèque 45 exercices, suggestions de séances, 16 packs de
  programmes filtrables (salle/maison, durée, jours, PPL/split…).
- Création de séances, timer de repos avec bulle automatique,
  presets modifiables, confirmation de fin de séance.
- **Import / export JSON** dans Réglages : backup ancienne app v2
  ou export MuscuApp, export partageable de tes programmes.
- Motion design sobre, respect du réglage « réduire les animations ».

## Limites connues (alpha)

- Signature debug : pas de mise à jour automatique, réinstaller
  l'APK de la prochaine release par-dessus.
- Bulle par-dessus les autres applis : permission Android à
  autoriser dans les réglages du téléphone ; en arrière-plan, le
  repos reste visible en notification avec compte à rebours.
- Les charges des suggestions/packs démarrent à 0 kg.
