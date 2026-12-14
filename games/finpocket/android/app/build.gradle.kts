plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.plugin.compose")
}
android {
    namespace = "com.finpocket.budget"
    compileSdk = 36
    defaultConfig { applicationId = "com.finpocket.budget"; minSdk = 26; targetSdk = 36; versionCode = 6; versionName = "0.2.3" }
    buildTypes {
        debug { applicationIdSuffix = ".test" }
        release {
            isDebuggable = false
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
        create("phoneTest") {
            initWith(getByName("release"))
            applicationIdSuffix = ".test"
            isDebuggable = false
            signingConfig = null
            matchingFallbacks += listOf("release")
        }
    }
    buildFeatures { compose = true }
    compileOptions { sourceCompatibility = JavaVersion.VERSION_17; targetCompatibility = JavaVersion.VERSION_17 }
}
kotlin { jvmToolchain(17) }
dependencies {
    implementation(platform("androidx.compose:compose-bom:2025.10.01"))
    implementation("androidx.activity:activity-compose:1.11.0")
    implementation("androidx.compose.material3:material3")
    testImplementation("junit:junit:4.13.2")
}
