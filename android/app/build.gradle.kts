plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.spensr"
    compileSdk = 36
    ndkVersion = "27.0.12077973"

    compileOptions {
        // ✅ ENABLE CORE LIBRARY DESUGARING
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // Unique Application ID
        applicationId = "com.example.spensr"

        // Minimum Android version supported
        minSdk = 24

        // Target latest Android SDK for plugin compatibility
        targetSdk = 36

        versionCode = flutter.versionCode
        versionName = flutter.versionName
        
        // ✅ ENABLE MULTIDEX
        multiDexEnabled = true
    }

    buildTypes {
        release {
            // Using debug signing for now
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

// ✅ ADD DESUGARING DEPENDENCY
dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}