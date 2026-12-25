plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.aureliusdc.cotifam"
    // Demandé par flutter_local_notifications.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Dates récentes de Java sur les anciens Android, pour les notifications.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.aureliusdc.cotifam"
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

    // La clé n'est jamais dans le dépôt : GitHub Actions donne son emplacement.
    // Sans elle, l'APK reçoit une clé jetable, différente à chaque machine.
    val cheminCle = System.getenv("COTIFAM_CLE").orEmpty()
    if (cheminCle.isNotEmpty()) {
        signingConfigs.create("cotifam") {
            storeFile = file(cheminCle)
            storePassword = System.getenv("COTIFAM_CLE_MOT_DE_PASSE")
            keyAlias = "cotifam"
            keyPassword = System.getenv("COTIFAM_CLE_MOT_DE_PASSE")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (cheminCle.isEmpty()) "debug" else "cotifam")
        }
        // Celle des essais sur Android simulé, allégée comme l'APK livré : un
        // élément retiré à tort se verrait.
        getByName("profile") {
            isDebuggable = false
            isMinifyEnabled = true
            isShrinkResources = true
            setProguardFiles(buildTypes.getByName("release").proguardFiles)
        }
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
