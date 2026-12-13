import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val appId = "id.nebengdong.app"

// Kunci tanda tangan rilis; filenya tidak pernah masuk repo.
val releaseKey = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

// Tanpa alamat server, aplikasi memakai data latihan dan menerima login apa
// saja. Itu tidak boleh sampai ke pengguna.
val dartDefines = (findProperty("dart-defines") as String?).orEmpty()
    .split(",").filter { it.isNotEmpty() }
    .map { String(Base64.getDecoder().decode(it)) }
gradle.taskGraph.whenReady {
    val release = allTasks.any { it.project == project && it.name.matches(Regex("(assemble|bundle|package).*Release")) }
    if (release && dartDefines.none { it.startsWith("API_BASE_URL=https://") }) {
        throw GradleException("Versi rilis wajib diberi --dart-define=API_BASE_URL=https://...")
    }
}

android {
    namespace = appId
    // flutter_local_notifications 23 dan androidx.core 1.19 butuh API 37.
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Dibutuhkan flutter_local_notifications.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = appId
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
        if (!releaseKey.isEmpty) {
            create("release") {
                storeFile = file(releaseKey.getProperty("storeFile"))
                storePassword = releaseKey.getProperty("storePassword")
                keyAlias = releaseKey.getProperty("keyAlias")
                keyPassword = releaseKey.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release")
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
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

// Firebase (notifikasi) hanya aktif bila android/app/google-services.json ada.
// File itu tidak di repo publik: dibagikan lewat grup. Tanpa file ini aplikasi
// tetap bisa dibangun, hanya notifikasinya mati. Isinya harus memuat ID
// aplikasi ini; file lama (com.example...) dilewati.
val firebaseConfig = file("google-services.json")
if (firebaseConfig.exists() && firebaseConfig.readText().contains("\"$appId\"")) {
    apply(plugin = "com.google.gms.google-services")
}
