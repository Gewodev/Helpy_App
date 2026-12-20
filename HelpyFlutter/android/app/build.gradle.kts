plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseKeys = listOf(
    "HELPY_ANDROID_KEYSTORE",
    "HELPY_ANDROID_STORE_PASSWORD",
    "HELPY_ANDROID_KEY_ALIAS",
    "HELPY_ANDROID_KEY_PASSWORD",
).associateWith { providers.environmentVariable(it).orNull }

val releaseSigned = releaseKeys.values.all { !it.isNullOrBlank() }
if (releaseKeys.values.any { !it.isNullOrBlank() } && !releaseSigned) {
    error("Configure all four HELPY_ANDROID signing variables together.")
}

android {
    namespace = "com.example.helpy_flutter"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = providers.environmentVariable("HELPY_ANDROID_APPLICATION_ID")
            .orElse("com.example.helpy_flutter").get()
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    if (releaseSigned) {
        signingConfigs {
            create("helpyRelease") {
                storeFile = file(releaseKeys.getValue("HELPY_ANDROID_KEYSTORE")!!)
                storePassword = releaseKeys.getValue("HELPY_ANDROID_STORE_PASSWORD")
                keyAlias = releaseKeys.getValue("HELPY_ANDROID_KEY_ALIAS")
                keyPassword = releaseKeys.getValue("HELPY_ANDROID_KEY_PASSWORD")
            }
        }
    }

    buildTypes.named("release") {
        proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        signingConfig = if (releaseSigned) {
            signingConfigs.getByName("helpyRelease")
        } else {
            signingConfigs.getByName("debug")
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
