import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Khoá tải lên Google Play. Cả key.properties lẫn tệp khoá đều không bao giờ đưa lên git.
val uploadKey = Properties().apply {
    rootProject.file("key.properties").takeIf { it.exists() }?.inputStream()?.use { load(it) }
}

android {
    namespace = "com.vinbs.quanlybe"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.vinbs.quanlybe"
        // Android 8: màn che TYPE_APPLICATION_OVERLAY và phân loại ứng dụng đều cần từ API 26.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (!uploadKey.isEmpty) {
            create("upload") {
                storeFile = file(uploadKey.getProperty("storeFile"))
                storePassword = uploadKey.getProperty("storePassword")
                keyAlias = uploadKey.getProperty("keyAlias")
                keyPassword = uploadKey.getProperty("keyPassword")
            }
        }
    }

    // Bản phát hành ký theo nơi phân phối; bản debug vẫn ký bằng khoá debug.
    flavorDimensions += "store"
    productFlavors {
        // APK tải từ máy chủ của mình. Ứng dụng tự báo và cài bản mới, nên mọi bản phải ký cùng khoá
        // với bản đã cài trên máy.
        create("direct") {
            dimension = "store"
            signingConfig = signingConfigs.getByName("debug")
        }
        // Google Play tự cập nhật ứng dụng và cấm ứng dụng tự cài bản mới. Thiếu key.properties thì
        // AAB không được ký và Play Console từ chối.
        create("play") {
            dimension = "store"
            signingConfig = signingConfigs.findByName("upload")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    testImplementation("junit:junit:4.13.2")
}

flutter {
    source = "../.."
}
