// Paste into android/app/build.gradle.kts. Reads android/key.properties, which is written by
// `./tvc keys props <slug> <android-dir>` locally and by the android-release workflow in CI.
// Add `key.properties` to the app repo's .gitignore.

import java.util.Properties

val keystoreProperties = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}

android {
    defaultConfig {
        // Plain Gradle apps only: CI passes the run-number based versionCode, local builds use 1.
        // Flutter apps keep `versionCode = flutter.versionCode` (CI passes --build-number).
        versionCode = System.getenv("TVC_VERSION_CODE")?.toInt() ?: 1
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String?
            keyPassword = keystoreProperties["keyPassword"] as String?
            storeFile = (keystoreProperties["storeFile"] as String?)?.let { file(it) }
            storePassword = keystoreProperties["storePassword"] as String?
            storeType = "PKCS12"
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
        }
    }
}
