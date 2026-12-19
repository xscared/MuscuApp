# Signature MuscuApp — alpha debug, puis clé release

## État au 2026-12-19

- L'alpha publiée jusqu'ici est signée avec la clé **debug**. Elle
  s'installe et se met à jour par-dessus elle-même, données
  conservées, tant que la signature ne change pas.
- Arsene a généré et vérifié sa vraie clé release sur son PC Linux
  (alias `muscuapp`). Le mot de passe est dans son gestionnaire
  Firefox ; ni la clé ni le mot de passe ne doivent être collés dans
  le chat, commités ou mis dans le dépôt public.
- Les secrets GitHub `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`,
  `KEY_ALIAS` et `KEY_PASSWORD` sont configurés dans
  `xscared/MuscuApp`.
- **Sauvegarde encore à faire** : le keystore n'existe pour l'instant
  que sur le PC d'Arsene, plus sa copie encodée dans les secrets
  GitHub. Les secrets permettent à la CI de signer, mais ils ne sont
  pas récupérables comme sauvegarde. Copier le fichier `.jks` sur
  une clé USB, un disque externe ou un cloud privé dès que possible.
  Sans cette clé, impossible de publier une mise à jour qui
  s'installe par-dessus la v1.0.0.

## Source CI et workflow actif

Muse ne peut pas modifier `.github/workflows/**` (pas de permission
Workflows). La source à jour est donc :

- source : `flutter/ci/release-apk.yml`
- destination à recopier par Arsene :
  `.github/workflows/release-apk.yml`
- branche : `migration/flutter`

La copie du workflow ne publie rien à elle seule : la version de
`flutter/pubspec.yaml` n'a pas changé, donc le run teste/build et
valide la signature sans créer de release.

## Règles de publication

La version vient de `flutter/pubspec.yaml` : `version: X.Y.Z+N`.

- `X >= 1` : release stable `muscuapp-flutter-vX.Y.Z`, asset
  `MuscuApp-X.Y.Z.apk`, non-prerelease. Le préfixe
  `muscuapp-flutter-` évite le conflit avec les anciennes releases
  Kotlin `v1.0.0` à `v1.0.7`, qui restent intactes ; la version
  affichée par l'app reste `X.Y.Z`. Les 4 secrets sont
  obligatoires ; si l'un manque ou est invalide, le workflow échoue.
  Il n'y a **aucun fallback debug** pour une version 1.x.
- `X = 0` : prerelease `vX.Y.Z-alpha`, asset
  `MuscuApp-X.Y.Z-alpha.apk`, signée debug pour rester installable
  par-dessus l'alpha actuelle. Si les secrets sont présents, ils sont
  quand même validés ; un build de contrôle non publié utilise la
  vraie clé pour valider toute la chaîne.
- Un push ne publie que si la version de `pubspec.yaml` a changé
  dans ce push. Les autres pushs sous `flutter/**` lancent les tests
  et le build sans publier.
- `workflow_dispatch` publie explicitement la version courante,
  utile par exemple après un correctif CI sans nouveau bump.
- Si la release ou le tag dérivé de la version existe déjà, le
  workflow échoue avant de publier. Aucune release n'est écrasée avec
  `--clobber`. Pour publier à nouveau : bump `versionName` **et**
  `versionCode`, ou supprime manuellement une release/tag incomplet
  avant de relancer.
- Après le build, la CI vérifie `versionName`/`versionCode` dans
  l'APK et compare le certificat SHA-256 de l'APK à celui du
  keystore pour une signature release. Elle publie aussi le checksum
  SHA-256 de l'APK.

## Passer à la v1.0.0

1. Arsene recopie `flutter/ci/release-apk.yml` vers
   `.github/workflows/release-apk.yml` sur `migration/flutter`.
2. Le run déclenché par cette copie doit passer en build de contrôle
   sans publication (version encore `0.1.2+3`).
3. Phase 2 : bump `flutter/pubspec.yaml` en `1.0.0+4`, push sur
   `migration/flutter`. Le changement de version déclenche la
   publication de `muscuapp-flutter-v1.0.0` avec
   `MuscuApp-1.0.0.apk`, signée avec la vraie clé.
4. Sur le téléphone : exporter le JSON depuis l'alpha, désinstaller
   l'alpha une seule fois, installer la v1.0.0, réimporter le JSON.
   Android refuse l'installation par-dessus l'alpha debug parce que
   la signature change. Ensuite, toutes les mises à jour signées
   avec la même clé conservent les données.

## Versions suivantes

À chaque release publiée, incrémenter `versionName` et le `+N`
(`versionCode`) dans `pubspec.yaml`, par exemple `1.0.1+5` après
`1.0.0+4`, ce qui donne le tag `muscuapp-flutter-v1.0.1`. Ne jamais
réutiliser un tag déjà publié ni republier un APK avec un
`versionCode` inférieur ou égal à celui déjà installé.

## Local

Pour signer en local : copier `android/key.properties.example` en
`android/key.properties`, remplir chemin et mots de passe. Ce fichier
et les `*.jks` / `*.keystore` sont gitignorés. En CI, le workflow
reconstruit le keystore et `key.properties` uniquement dans le
runner, depuis les secrets, puis les supprime en fin de job.
