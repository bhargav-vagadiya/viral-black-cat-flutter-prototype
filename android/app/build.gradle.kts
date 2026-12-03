plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.viralblackcat.viral_black_cat"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.viralblackcat.viral_black_cat"
        minSdk = maxOf(flutter.minSdkVersion, 24)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    androidResources {
        // MediaPlayer.setDataSource(AssetFileDescriptor) requires the MP4 assets
        // to remain uncompressed inside the APK.
        noCompress += "mp4"
    }

    sourceSets {
        getByName("main") {
            // Keep source assets in the repository root; package them directly without
            // copying or re-encoding them during CI.
            assets.srcDirs(
                "src/main/assets",
                "../../assets/videos",
                "../../assets/models"
            )
            // These two source roots each contain a documentation README.md.
            // They are repository docs, not runtime assets; exclude both copies
            // so AGP does not fail mergeDebugAssets on duplicate relative paths.
            assets.exclude("README.md")
        }
    }

    buildTypes {
        release {
            // Temporary debug signing keeps local release-mode smoke tests runnable.
            // Replace with a private release keystore before Play Store distribution.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    implementation("com.google.android.filament:filament-android:1.81.0")
    implementation("com.google.android.filament:gltfio-android:1.81.0")
    implementation("com.google.android.filament:filament-utils-android:1.81.0")
}

flutter {
    source = "../.."
}
