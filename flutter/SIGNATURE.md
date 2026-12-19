# Signature MuscuApp — alpha debug aujourd'hui, clé normale demain

## État actuel
Sans clé configurée, l'APK release est signé avec la clé **debug**
(fallback dans `android/app/build.gradle.kts`). Il s'installe et se
met à jour par-dessus lui-même, données conservées, tant que la
signature ne change pas.

## Passer à une vraie clé (une seule fois, à garder précieusement)
1. Générer le keystore (sur ton PC, jamais dans le repo) :
   `keytool -genkeypair -v -keystore muscuapp-release.jks -alias muscuapp -keyalg RSA -keysize 2048 -validity 10000`
2. Local : copier `android/key.properties.example` en
   `android/key.properties`, remplir chemin et mots de passe.
   Ce fichier et les `*.jks` sont gitignorés.
3. CI GitHub : créer les secrets `KEYSTORE_BASE64`,
   `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`, puis ajouter au
   workflow (`.github/workflows/release-apk.yml`, à recopier depuis
   `flutter/ci/release-apk.yml`) l'étape qui décode le keystore et
   écrit `flutter/android/key.properties` depuis les secrets.
   `build.gradle.kts` lit ce fichier (pattern officiel Flutter) ;
   sans lui, fallback debug.
4. **Attention** : changer de signature = Android refuse la mise à
   jour par-dessus l'alpha debug. Il faudra désinstaller l'alpha
   (exporter le JSON avant pour garder le programme), installer la
   version signée normalement, réimporter. Ensuite, toutes les
   mises à jour signées avec la même clé conservent les données.

## versionCode
`pubspec.yaml` : `version: X.Y.Z+N`. Incrémenter `+N` à chaque
release publiée (0.1.1+2 pour celle-ci). Ne jamais republier un
APK avec un versionCode inférieur à celui déjà installé.
