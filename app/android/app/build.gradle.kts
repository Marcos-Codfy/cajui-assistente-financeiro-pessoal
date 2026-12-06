plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// O APK de demonstração (`-P cajuiDemo=true`, ver `scripts/apk-demo.ps1`)
// é outro app no aparelho: outro pacote e outro nome. Instalado no celular
// de quem usa o Cajui de verdade, ele não toca no livro do app de uso.
val demo = project.hasProperty("cajuiDemo")

android {
    namespace = "app.cajui"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = if (demo) "app.cajui.demo" else "app.cajui"
        manifestPlaceholders["appLabel"] = if (demo) "Cajui Demo" else "Cajui"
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

    // Só as arquiteturas de celular de verdade (ARM). As bibliotecas da voz
    // (BL-135) e do OCR trazem também as de emulador, que somavam uns 45 MB
    // ao APK sem servir a ninguém. O filtro de ABI o plugin do Flutter
    // refaz; a exclusão no empacotamento, não.
    packaging {
        jniLibs { excludes += listOf("lib/x86/**", "lib/x86_64/**") }
    }

    buildTypes {
        release {
            // Assinado com a chave de depuração até a Fase 7, que cria a chave de
            // publicação fora do repositório (nenhuma chave é versionada).
            signingConfig = signingConfigs.getByName("debug")
            // As regras do próprio app somam-se às do Flutter e às das
            // bibliotecas: ver `proguard-rules.pro`.
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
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
    // OCR no aparelho, com o modelo embutido no APK: lê sem rede desde a
    // primeira vez e não depende do Google Play Services (ADR-007).
    implementation("com.google.mlkit:text-recognition:16.0.1")
    // A voz da Juju no aparelho (BL-135): o Kokoro roda pelo sherpa-onnx; o
    // modelo é baixado uma vez, em .tar.bz2, e aberto pelo commons-compress.
    implementation("com.github.k2-fsa.sherpa-onnx:sherpa-onnx:v1.13.8")
    implementation("org.apache.commons:commons-compress:1.27.1")
    // Testes de unidade da parte nativa: só lógica pura, sem aparelho.
    testImplementation("junit:junit:4.13.2")
}
