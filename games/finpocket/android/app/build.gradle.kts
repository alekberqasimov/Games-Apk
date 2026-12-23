plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.plugin.compose")
    id("com.google.devtools.ksp")
}
android {
    namespace = "com.finpocket.budget"
    compileSdk = 36
    defaultConfig { applicationId = "com.finpocket.budget"; minSdk = 26; targetSdk = 36; versionCode = 37; versionName = "0.4.3-rc1"; testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"; buildConfigField("boolean","PERSISTENT_PREVIEW","false"); buildConfigField("boolean","END_USER_UI","false") }
    buildTypes {
        debug { applicationIdSuffix = ".test"; buildConfigField("boolean","PERSISTENT_PREVIEW","true") }
        release {
            buildConfigField("boolean","PERSISTENT_PREVIEW","true")
            buildConfigField("boolean","END_USER_UI","true")
            isDebuggable = false
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
        create("phoneTest") {
            initWith(getByName("release"))
            applicationIdSuffix = ".test"
            buildConfigField("boolean","PERSISTENT_PREVIEW","false")
            buildConfigField("boolean","END_USER_UI","false")
            isDebuggable = false
            signingConfig = null
            matchingFallbacks += listOf("release")
        }
    }
    // End-user-equivalent R8 build, isolated from the future Play package.
    // Never put a temporary test signer on the actual production package.
    buildTypes.create("userAcceptance") {
        initWith(buildTypes.getByName("release"))
        applicationIdSuffix = ".uat"
        isDebuggable = false
        signingConfig = null
        matchingFallbacks += listOf("release")
        buildConfigField("boolean","PERSISTENT_PREVIEW","true")
        buildConfigField("boolean","END_USER_UI","true")
    }
    // Owner-approved one-off development APK, separate from the owner-signed UAT.
    buildTypes.create("quickTest") {
        initWith(buildTypes.getByName("debug"))
        applicationIdSuffix = ".devtest"
        versionNameSuffix = "-devtest"
        isDebuggable = true
        signingConfig = signingConfigs.getByName("debug")
        matchingFallbacks += listOf("debug")
        buildConfigField("boolean","PERSISTENT_PREVIEW","true")
        buildConfigField("boolean","END_USER_UI","true")
    }
    sourceSets.getByName("quickTest").res.srcDir("src/endUser/res")
    sourceSets.getByName("release").res.srcDir("src/endUser/res")
    sourceSets.getByName("userAcceptance").res.srcDir("src/endUser/res")
    sourceSets.getByName("androidTest").assets.srcDir("$projectDir/schemas")
    buildFeatures { compose = true; buildConfig = true }
    compileOptions { sourceCompatibility = JavaVersion.VERSION_17; targetCompatibility = JavaVersion.VERSION_17 }
}
kotlin { jvmToolchain(17) }
ksp { arg("room.schemaLocation", "$projectDir/schemas") }
dependencies {
    implementation("com.google.mlkit:text-recognition:16.0.1")
    implementation("androidx.exifinterface:exifinterface:1.4.1")
    implementation(platform("androidx.compose:compose-bom:2025.10.01"))
    implementation("androidx.activity:activity-compose:1.11.0")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.room:room-runtime:2.8.4")
    ksp("androidx.room:room-compiler:2.8.4")
    implementation("androidx.sqlite:sqlite:2.6.2")
    implementation("net.zetetic:sqlcipher-android:4.17.0")
    testImplementation("junit:junit:4.13.2")
    androidTestImplementation(platform("androidx.compose:compose-bom:2025.10.01"))
    androidTestImplementation("androidx.compose.ui:ui-test-junit4")
    androidTestImplementation("androidx.test:runner:1.6.2")
    androidTestImplementation("androidx.test.ext:junit:1.2.1")
}
