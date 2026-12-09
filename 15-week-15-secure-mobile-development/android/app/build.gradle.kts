plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// google-services.json tidak disimpan di repository, jadi plugin Firebase hanya
// diterapkan ketika file konfigurasi itu tersedia (misalnya di mesin lokal). CI
// tetap dapat membangun APK/AAB tanpa file tersebut.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
    apply(plugin = "com.google.firebase.crashlytics")
}

android {
    namespace = "com.example.campus_notify"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.campus_notify"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        // Signing beta dibaca dari environment; keystore dan password tidak
        // pernah disimpan di repository maupun di log CI.
        val betaKeystorePath = System.getenv("BETA_KEYSTORE_PATH")
        if (betaKeystorePath != null && file(betaKeystorePath).exists()) {
            create("beta") {
                storeFile = file(betaKeystorePath)
                storePassword = System.getenv("BETA_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("BETA_KEY_ALIAS")
                keyPassword = System.getenv("BETA_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            // Tanpa keystore beta (mesin lokal/CI) build memakai debug key supaya
            // artefak tetap bisa diinstal di perangkat uji.
            signingConfig =
                signingConfigs.findByName("beta") ?: signingConfigs.getByName("debug")
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
