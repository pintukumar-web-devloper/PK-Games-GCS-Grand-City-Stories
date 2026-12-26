plugins {
    id("com.android.library")
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "com.pkgames.gcsofflineai"
    compileSdk = 34

    defaultConfig {
        minSdk = 24
        manifestPlaceholders["godotPluginName"] = "GCSOfflineAI"
        manifestPlaceholders["godotPluginPackageName"] = "com.pkgames.gcsofflineai"
        buildConfigField("String", "GODOT_PLUGIN_NAME", "\"GCSOfflineAI\"")
        setProperty("archivesBaseName", "GCSOfflineAI")
    }

    buildFeatures { buildConfig = true }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions { jvmTarget = "17" }
}

repositories {
    google()
    mavenCentral()
    maven(url = "https://jitpack.io")
}

dependencies {
    // Match this dependency to the project's Godot 4.3 version.
    implementation("org.godotengine:godot:4.3.0.stable")
    // sherpa-onnx Android runtime for on-device ASR/TTS.
    implementation("com.github.k2-fsa.sherpa-onnx:sherpa-onnx:v1.13.5")
}
