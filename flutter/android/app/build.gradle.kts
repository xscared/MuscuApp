plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Signature release : voir SIGNATURE.md. Configuration préparée dans
// android/key.properties.example + secrets CI (flutter/ci/release-apk.yml).
// En attendant l'activation, fallback signature debug (alpha).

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

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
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
