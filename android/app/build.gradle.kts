plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "br.com.mrxatecnologia.tercovirtual"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "br.com.mrxatecnologia.tercovirtual"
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

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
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

// Depois do release, deixa ao lado do `app-release.apk` (que o `flutter build`
// espera) uma cópia com nome rastreável: `terco-virtual-<versão>.apk`.
afterEvaluate {
    tasks.named("assembleRelease") {
        doLast {
            val versionName = android.defaultConfig.versionName ?: "dev"
            val source = layout.buildDirectory
                .file("outputs/apk/release/app-release.apk").get().asFile
            val target = rootProject.layout.buildDirectory
                .file("app/outputs/flutter-apk/terco-virtual-$versionName.apk").get().asFile
            if (source.exists()) {
                source.copyTo(target, overwrite = true)
                logger.lifecycle("APK nomeado: ${target.name}")
            }
        }
    }
}
