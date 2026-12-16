import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// 릴리스 서명 키 정보. android/key.properties는 git에 올리지 않는다(android/.gitignore).
// PC에서는 C:\keys\osondoson-key.properties를 android/key.properties로 복사해 둔다.
// 이 파일이 없으면 릴리스 빌드도 디버그 키로 서명한다(가족 폰에 깔 APK는 반드시 파일이 있는 상태로 만든다:
// 디버그 키로 서명한 APK를 깔면 나중에 릴리스 키 APK로 업데이트할 수 없다).
val keystoreProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) {
        file.inputStream().use { load(it) }
    }
}
val hasReleaseKey = keystoreProperties.getProperty("storeFile") != null

// flutter build/run의 --dart-define-from-file 값은 gradle에 "dart-defines" 속성(쉼표로 이은 base64)으로 넘어온다.
// 카카오 로그인이 돌아올 주소(kakao{키}://oauth)를 AndroidManifest에 넣으려고 여기서 KAKAO_NATIVE_APP_KEY를 꺼낸다.
// 키를 manifest에 직접 쓰지 않는 이유: 키는 git에 넣지 않는다(프로젝트 규칙).
val dartDefines: Map<String, String> = (project.findProperty("dart-defines") as String?)
    ?.split(",")
    ?.mapNotNull { encoded ->
        val decoded = String(Base64.getDecoder().decode(encoded), Charsets.UTF_8)
        val separator = decoded.indexOf('=')
        if (separator > 0) decoded.substring(0, separator) to decoded.substring(separator + 1) else null
    }
    ?.toMap()
    ?: emptyMap()
val kakaoNativeAppKey = dartDefines["KAKAO_NATIVE_APP_KEY"] ?: ""

// FCM 설정 파일. secrets/firebase/google-services.json을 android/app/에 복사해 둔다(git에는 올리지 않는다).
// 없으면 플러그인을 걸지 않고 빌드한다. 그때 앱은 푸시 없이 돈다(PushService가 Firebase 초기화 실패를 조용히 넘긴다).
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

android {
    namespace = "com.osondoson.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // flutter_local_notifications(앱이 켜져 있을 때 알림 띄우기)가 java.time을 쓴다. 옛 Android에서도 돌게 desugaring을 켠다.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // 카카오, 구글 콘솔에 등록한 패키지명과 같아야 한다. 바꾸면 두 콘솔과 서버 InviteProperties도 같이 바꾼다.
        applicationId = "com.osondoson.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // Health Connect(health 플러그인)가 26부터 된다. 가족 폰이 Android 8 아래일 일은 거의 없다.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // 키가 없으면(가짜 모드 빌드) 아무 앱도 쓰지 않을 주소로 둔다. 빈 scheme은 manifest 병합에서 오류가 난다.
        manifestPlaceholders["kakaoScheme"] =
            if (kakaoNativeAppKey.isNotEmpty()) "kakao$kakaoNativeAppKey" else "kakao-not-configured"
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseKey) {
                signingConfigs.getByName("release")
            } else {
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
