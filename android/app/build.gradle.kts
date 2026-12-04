import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing (phase 5): android/key.properties, never committed (see the
// README, "Release build"): storeFile, storePassword, keyAlias, keyPassword.
// Without it the release APK is signed with the debug key, so a PC or CI
// without the key still builds; such an APK cannot update one signed with the
// release key.
val keyProps = Properties()
val keyFile = rootProject.file("key.properties")
if (keyFile.exists()) keyProps.load(FileInputStream(keyFile))

android {
    namespace = "in.fitschool.fit_transport_crew"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // awesome_notifications uses java.time on older Android versions
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // Cannot change after the first release (docs/DRIVER_APP_DESIGN.md decision 8).
        applicationId = "in.fitschool.crew"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keyFile.exists()) {
            create("release") {
                storeFile = file(keyProps.getProperty("storeFile"))
                storePassword = keyProps.getProperty("storePassword")
                keyAlias = keyProps.getProperty("keyAlias")
                keyPassword = keyProps.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (keyFile.exists()) "release" else "debug")
            // hardening: R8 shrinks and obfuscates the Java/Kotlin side (the Dart side
            // with flutter build apk --obfuscate --split-debug-info)
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    // the AppCompat launch themes (local_auth needs them for the fingerprint dialog)
    implementation("androidx.appcompat:appcompat:1.7.0")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
