plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Signature release (préparée 2026-12-19) : clé normale lue depuis
// android/key.properties (jamais versionné) ou variables CI
// KEYSTORE_PATH / KEYSTORE_PASSWORD / KEY_ALIAS / KEY_PASSWORD.
// Sans clé : fallback signature debug (alpha actuelle). Aucune clé,
// aucun mot de passe dans le repo. Voir SIGNATURE.md.
val keyProperties = java.util.Properties()
val keyPropertiesFile = rootProject.file("key.properties")
if (keyPropertiesFile.exists()) {
    keyProperties.load(java.io.FileInputStream(keyPropertiesFile))
}
val keystorePath: String? =
    keyProperties.getProperty("storeFile") ?: System.getenv("KEYSTORE_PATH")
val keystorePassword: String? =
    keyProperties.getProperty("storePassword") ?: System.getenv("KEYSTORE_PASSWORD")
val releaseKeyAlias: String? =
    keyProperties.getProperty("keyAlias") ?: System.getenv("KEY_ALIAS")
val releaseKeyPassword: String? =
    keyProperties.getProperty("keyPassword") ?: System.getenv("KEY_PASSWORD")
val hasReleaseKey = keystorePath?.let { file(it).exists() } ?: false

android {
    namespace = "com.arsene.muscuapp"
    compileSdk = 37 // requis par flutter_local_notifications 23 (AAR metadata)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Requis par flutter_local_notifications
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.arsene.muscuapp"
        minSdk = 26 // requis par HyperIsland-ToolKit (HyperOS)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                storeFile = file(keystorePath!!)
                storePassword = keystorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }
    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(
                if (hasReleaseKey) "release" else "debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    // Payload Hyper Island Xiaomi (Apache-2.0)
    implementation("io.github.d4viddf:hyperisland_kit:0.4.5")
}
