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
        // Lo exige flutter_local_notifications para programar avisos.
        isCoreLibraryDesugaringEnabled = true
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

    lint {
        // AGP 9.3.1 lint-gradle calls JDK 21 List.removeLast(); keep release builds green on JDK 17 while running full lint on JDK 21+ (CI).
        checkReleaseBuilds = JavaVersion.current().isCompatibleWith(JavaVersion.VERSION_21)
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
