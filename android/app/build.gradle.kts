import java.util.Properties
import java.io.FileInputStream
import java.nio.file.Files
import java.security.KeyStore
import java.security.MessageDigest

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.casauniversitariadelagua.sistema_asistencia_mobile"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String?
            keyPassword = keystoreProperties["keyPassword"] as String?
            val storeFilePath = keystoreProperties["storeFile"] as String?
            storeFile = storeFilePath?.let { path ->
                val f = file(path)
                if (f.exists()) f else rootProject.file(path)
            }
            storePassword = keystoreProperties["storePassword"] as String?
        }
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.casauniversitariadelagua.sistema_asistencia_mobile"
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
        val resolvedReleaseSigning = if (keystorePropertiesFile.exists()) {
            val rel = signingConfigs.getByName("release")
            val ksFile = rel.storeFile
            if (ksFile?.exists() == true) {
                val sha256 = try {
                    val ks = KeyStore.getInstance(KeyStore.getDefaultType())
                    FileInputStream(ksFile).use { fis ->
                        ks.load(fis, rel.storePassword?.toCharArray())
                    }
                    val cert = ks.getCertificate(rel.keyAlias)
                    val digest = MessageDigest.getInstance("SHA-256").digest(cert.encoded)
                    digest.joinToString(":") { "%02X".format(it) }.take(23) + "..."
                } catch (_: Exception) {
                    "N/A"
                }
                println("--> [SIGNING] Usando Release Keystore: ${ksFile.name} (alias: ${rel.keyAlias}, SHA-256: $sha256)")
                rel
            } else {
                println("--> [SIGNING] AVISO: Archivo keystore no encontrado en disco. Usando DEBUG.")
                signingConfigs.getByName("debug")
            }
        } else {
            println("--> [SIGNING] AVISO: key.properties no encontrado. Usando DEBUG.")
            signingConfigs.getByName("debug")
        }

        debug {
            signingConfig = resolvedReleaseSigning
        }

        release {
            signingConfig = resolvedReleaseSigning
            // Habilitar R8 para eliminar código no usado y optimizar el bytecode.
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }

    packaging {
        jniLibs {
            useLegacyPackaging = true
            pickFirsts.addAll(
                listOf(
                    "**/libc++_shared.so",
                    "**/libdartjni.so",
                    "**/libdatastore_shared_counter.so"
                )
            )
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

// Desactivar extracción de tablas de símbolos nativos en release (solo usadas en Google Play Console AABs,
// causan AccessDeniedException en Windows al compilar APK directo).
tasks.matching { it.name.contains("NativeSymbolTables") }.configureEach {
    enabled = false
}

fun clearDosReadOnly(dir: File) {
    if (!dir.exists()) return
    dir.walkBottomUp().forEach { f ->
        try {
            Files.setAttribute(f.toPath(), "dos:readonly", false)
        } catch (_: Exception) {
            f.setWritable(true)
        }
    }
}

// Limpiar atributo DOS ReadOnly de Windows en build/intermediates y build/outputs
// antes de compilar, empaquetar o fusionar librerías nativas/assets.
tasks.matching {
    it.name == "preBuild" ||
        it.name.contains("NativeLibs") ||
        it.name.startsWith("package") ||
        it.name.startsWith("cleanMerge")
}.configureEach {
    doFirst {
        val buildDir = project.layout.buildDirectory.asFile.get()
        if (name.contains("NativeLibs")) {
            val nativeLibsDir = File(buildDir, "intermediates/merged_native_libs")
            clearDosReadOnly(nativeLibsDir)
            nativeLibsDir.deleteRecursively()
        } else if (name.startsWith("package")) {
            clearDosReadOnly(File(buildDir, "intermediates"))
            val outputsDir = File(buildDir, "outputs/apk")
            clearDosReadOnly(outputsDir)
            outputsDir.deleteRecursively()
        } else {
            clearDosReadOnly(File(buildDir, "intermediates"))
            clearDosReadOnly(File(buildDir, "outputs"))
        }
    }
}
