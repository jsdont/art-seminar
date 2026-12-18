import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties().apply {
    if (keystorePropertiesFile.isFile) {
        keystorePropertiesFile.inputStream().use { load(it) }
    }
}
val releaseStoreFile = keystoreProperties.getProperty("storeFile")
    ?.takeIf { it.isNotBlank() }
    ?.let { file(it) }

val checkReleaseCredentials = tasks.register("checkReleaseCredentials") {
    val propertiesFile = keystorePropertiesFile
    val store = releaseStoreFile
    val missing = listOf("storeFile", "keyAlias", "storePassword", "keyPassword")
        .filter { keystoreProperties.getProperty(it).isNullOrBlank() }
    doLast {
        if (!propertiesFile.isFile) {
            throw GradleException("Release signing requires android/key.properties.")
        }
        if (missing.isNotEmpty()) {
            throw GradleException("Missing release signing fields in android/key.properties: " + missing.joinToString())
        }
        if (store?.isFile != true) {
            throw GradleException("Release keystore not found. Check storeFile in android/key.properties.")
        }
    }
}

tasks.matching { it.name == "preReleaseBuild" || it.name == "validateSigningRelease" }
    .configureEach { dependsOn(checkReleaseCredentials) }

android {
    namespace = "kz.jsdont.art_seminar"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "kz.jsdont.art_seminar"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties.getProperty("keyAlias")
            keyPassword = keystoreProperties.getProperty("keyPassword")
            storeFile = releaseStoreFile
            storePassword = keystoreProperties.getProperty("storePassword")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = true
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
