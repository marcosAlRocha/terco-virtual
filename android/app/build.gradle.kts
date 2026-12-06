import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Chave de upload: lida de `android/key.properties` (fora do git). Sem o arquivo
// (clone novo, CI de PR), o release cai na chave de depuração e avisa no log.
val keyProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}
val hasUploadKey = keyProperties.containsKey("storeFile")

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

    signingConfigs {
        if (hasUploadKey) {
            create("upload") {
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasUploadKey) {
                signingConfigs.getByName("upload")
            } else {
                logger.warn("key.properties ausente: release assinado com a chave de DEPURAÇÃO (não serve para a Play Store).")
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
