plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.anticoplatform"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.anticoplatform"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += "app"
    productFlavors {
        create("customer") {
            dimension = "app"
            resValue("string", "app_name", "AnticoEvent")
        }
        create("admin") {
            dimension = "app"
            applicationIdSuffix = ".admin"
            resValue("string", "app_name", "Antico Admin")
        }
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    implementation("androidx.appcompat:appcompat:1.7.0")
}

val flutterOutputDir = rootProject.projectDir.resolve("../build/app/outputs")
val flutterApkDir = flutterOutputDir.resolve("flutter-apk")
val copyCustomerDebugApkForUnflavoredRun by tasks.registering {
    doLast {
        val customerApk = listOf(
            flutterApkDir.resolve("app-customer-debug.apk"),
            flutterOutputDir.resolve("apk/customer/debug/app-customer-debug.apk"),
        ).firstOrNull { it.exists() } ?: return@doLast

        flutterApkDir.mkdirs()
        customerApk.copyTo(flutterApkDir.resolve("app-debug.apk"), overwrite = true)

        val customerSha = flutterApkDir.resolve("app-customer-debug.apk.sha1")
        if (customerSha.exists()) {
            customerSha.copyTo(flutterApkDir.resolve("app-debug.apk.sha1"), overwrite = true)
        }
    }
}

tasks.matching { it.name == "assembleDebug" }.configureEach {
    finalizedBy(copyCustomerDebugApkForUnflavoredRun)
}
