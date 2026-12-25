import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The release key: android/key.properties (never in git) names the keystore and its passwords.
// Without that file a release build is signed with the debug key, so anyone can build the app.
val releaseKey = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

// The languages of the texts in res/values*/strings.xml, English (values/) first. Android's folder for Indonesian
// has its old code "in".
val appLanguages = listOf("en") + file("src/main/res").listFiles().orEmpty()
    .filter { it.name.startsWith("values-") && File(it, "strings.xml").exists() }
    .map { it.name.removePrefix("values-") }.map { if (it == "in") "id" else it }.sorted()

android {
    namespace = "dev.musicplayer.music_player"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // The ID on Google Play, which can never change. The code's own package keeps its older name.
        applicationId = "com.suzu.app"
        // Some libraries also bring 32-bit ARM and x86 code. Flutter keeps it, and Google Play would
        // then offer the app to phones that Suzu's own code is not built for. A build that is split
        // by phone type picks its type itself, and Gradle refuses both.
        if (findProperty("split-per-abi") != "true") {
            ndk {
                abiFilters.clear()
                abiFilters += "arm64-v8a"
            }
        }
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // On-device tests (src/androidTest): TagLib and Android's media reader need a real phone.
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
        // A switch that freezes the playback thread on purpose, to test the playback watchdog:
        // `ORG_GRADLE_PROJECT_freezeSwitch=true flutter build apk --release`. Off in every normal build.
        buildConfigField("boolean", "IS_FREEZE_SWITCH_ON", (findProperty("freezeSwitch") == "true").toString())
        buildConfigField("String", "APP_LANGUAGES", "\"${appLanguages.joinToString(",")}\"")
    }

    // Unit tests read the app's real strings.xml files and manifest, so they run as the Android version of targetSdk.
    testOptions {
        unitTests.isIncludeAndroidResources = true
        // Whole made-up songs lie in memory in some tests, next to the resources of several Android versions.
        unitTests.all { it.maxHeapSize = "1536m" }
    }

    buildFeatures {
        buildConfig = true
    }

    // Native song analysis (src/main/cpp): whisper.cpp language detection and Essentia BPM/key;
    // see its CMakeLists.txt.
    externalNativeBuild {
        cmake {
            path = file("src/main/cpp/CMakeLists.txt")
            version = "3.22.1"
        }
    }

    // The app has its own language picker, so a phone needs the texts of every language. Google Play would
    // otherwise install only those of the phone's languages, and notifications and widgets would stay in English.
    bundle {
        language {
            enableSplit = false
        }
    }

    // The detailed chord model (68 MB) is read straight from the APK, not through the app's heap.
    androidResources {
        noCompress += "tsumugi-chords.onnx"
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
            signingConfig = signingConfigs.getByName(if (releaseKey.isEmpty) "debug" else "release")
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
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

// Media3 1.11.1 is the newest stable release (checked on Google Maven, 2026-12-04).
val media3Version = "1.11.1"
val coroutinesVersion = "1.11.0"
// ONNX Runtime 1.32.0 is the newest release on Maven Central (checked 2026-12-05). Runs the
// Essentia models for on-phone song analysis (CPU execution provider).
val onnxRuntimeVersion = "1.32.0"
// WorkManager 2.12.0 is the newest stable release (checked on Google Maven, 2026-12-05). Runs the
// background song analysis job.
val workVersion = "2.12.0"
// TagLib for Android (Kyant's Apache-2.0 wrapper around TagLib, LGPL-2.1 / MPL-1.1) writes song
// tags for the tag editor. 1.0.6 (TagLib 2.2.1) is the newest on Maven Central (checked
// 2026-12-06) but needs compileSdk 37, which AGP 9.0.1 does not support yet; 1.0.5 has the same
// API and bundles TagLib from its 2025-09-04 master (after 2.1.1). Its known crash (wrapper issue
// #10) is in getMetadataPropertyValues, which this app does not call. Move to 1.0.6 with AGP.
val tagLibVersion = "1.0.5"

dependencies {
    implementation("androidx.media3:media3-exoplayer:$media3Version")
    implementation("androidx.media3:media3-session:$media3Version")
    // MetadataRetriever (moved out of media3-exoplayer in 1.9): reads a song's tags, for lyrics.
    implementation("androidx.media3:media3-inspector:$media3Version")
    // Trim song: cuts M4A/MP4 (AAC) files by copying their frames (no re-encoding).
    implementation("androidx.media3:media3-transformer:$media3Version")
    // Pigeon's generated Kotlin uses suspend functions; the guava artifact
    // turns Media3's ListenableFutures into suspend calls.
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:$coroutinesVersion")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-guava:$coroutinesVersion")
    // FileProvider for sharing exported files. 1.18.0 is the version Media3 and Flutter already
    // pull in, so declaring it changes nothing in the build.
    implementation("androidx.core:core:1.18.0")
    implementation("com.microsoft.onnxruntime:onnxruntime-android:$onnxRuntimeVersion")
    implementation("androidx.work:work-runtime-ktx:$workVersion")
    implementation("io.github.kyant0:taglib:$tagLibVersion")

    testImplementation("junit:junit:4.13.2")
    // Runs Media3 session and ExoPlayer code in JVM unit tests (playback security tests).
    testImplementation("org.robolectric:robolectric:4.18.1")
    testImplementation("androidx.test:core:1.7.0")
    // WorkManagerTestInitHelper and TestListenableWorkerBuilder (automatic backup job tests).
    testImplementation("androidx.work:work-testing:$workVersion")
    // On-device tests: `./gradlew :app:connectedDebugAndroidTest` (newest stable on Google Maven,
    // checked 2026-12-06).
    androidTestImplementation("androidx.test:runner:1.7.0")
    androidTestImplementation("androidx.test.ext:junit:1.3.0")
}

// The unit tests' resources are packed with the assets, which Flutter's own task puts there.
tasks.matching { it.name == "packageDebugUnitTestForUnitTest" }.configureEach { dependsOn("copyFlutterAssetsDebug") }

// Privacy guard: ONNX Runtime's AAR adds a start-up provider (ai.onnxruntime.TelemetryInitializer)
// that starts its 1DS telemetry uploader. AndroidManifest.xml removes it; this fails the build of
// every variant if a later merge or library update brings it (or any ai.onnxruntime.telemetry
// class) back into the merged manifest. See docs/architecture.md › Privacy.
abstract class CheckNoOrtTelemetryTask : DefaultTask() {
    @get:InputFile
    abstract val mergedManifest: RegularFileProperty

    @get:OutputFile
    abstract val checkedManifest: RegularFileProperty

    @TaskAction
    fun check() {
        val text = mergedManifest.get().asFile.readText()
        val found = listOf("ai.onnxruntime.TelemetryInitializer", "ai.onnxruntime.telemetry")
            .filter { it in text }
        if (found.isNotEmpty()) {
            throw GradleException(
                "The merged AndroidManifest.xml contains ONNX Runtime telemetry ($found). " +
                    "Remove it with tools:node=\"remove\" (see AndroidManifest.xml)."
            )
        }
        mergedManifest.get().asFile.copyTo(checkedManifest.get().asFile, overwrite = true)
    }
}

androidComponents {
    onVariants { variant ->
        val check = tasks.register<CheckNoOrtTelemetryTask>(
            "check${variant.name.replaceFirstChar { it.uppercase() }}NoOrtTelemetry"
        )
        variant.artifacts.use(check)
            .wiredWithFiles(CheckNoOrtTelemetryTask::mergedManifest, CheckNoOrtTelemetryTask::checkedManifest)
            .toTransform(com.android.build.api.artifact.SingleArtifact.MERGED_MANIFEST)
    }
}
