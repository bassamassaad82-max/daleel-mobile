import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    // Applies google-services.json so Firebase (push notifications) works.
    id("com.google.gms.google-services")
}

// Release signing config, loaded from android/key.properties (gitignored -
// see mobile/.gitignore). Run `keytool -genkey ...` to create the keystore
// referenced by storeFile, then fill in key.properties with the real
// passwords before building a release. Falls back to null (and effectively
// to debug signing further below) if the file isn't present yet, so debug
// builds and CI checks don't break for anyone who hasn't set it up.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseSigning = keystorePropertiesFile.exists()
if (hasReleaseSigning) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    // Must exactly match the package name locked in on Google Play Console
    // when the app listing was first created there (Play Console does not
    // allow changing a package name after the app exists) - it was entered
    // as "hajtak.tripocode" rather than the original "com.tripocode.daleel"
    // used during development, so the Flutter project was renamed to match.
    namespace = "hajtak.tripocode"
    // Overridden (rather than flutter.compileSdkVersion, which resolved to 33
    // on this machine's installed Flutter SDK) because several plugins'
    // Android dependencies require compiling against API 36+.
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Required by flutter_local_notifications (used to show foreground
        // push notifications) - it relies on java.time APIs that need to be
        // "desugared" (backported) to run on older Android versions.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        // Play Console: "hajtak.tripocode" is already taken by the old account,
        // so the Android store ID differs. `namespace` above stays unchanged so
        // MainActivity's package doesn't need to move. iOS keeps hajtak.tripocode.
        applicationId = "com.tripocode.hajtak"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        // Google Play requires targeting API 36 for new apps/updates from Aug 31, 2026.
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            // Uses the real upload key once android/key.properties exists
            // (see comment above); falls back to the debug key so
            // `flutter run --release` still works before that's set up.
            signingConfig = if (hasReleaseSigning) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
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
}
