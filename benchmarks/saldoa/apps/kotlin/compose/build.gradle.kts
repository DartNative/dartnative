plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.plugin.compose")
}
android {
    namespace = "bench.saldoa"
    compileSdk = 37
    defaultConfig { applicationId = "in.saldoa.bench.kotlin"; minSdk = 29; targetSdk = 36; versionCode = 1; versionName = "1" }
    buildFeatures { compose = true }
    sourceSets["main"].java.srcDir("../shared/java")
    sourceSets["main"].kotlin.srcDir("../shared/java")
    sourceSets["main"].res.srcDir("../shared/res")
    buildTypes { release {
        isMinifyEnabled = true; isShrinkResources = true
        proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"))
        signingConfig = signingConfigs.getByName("debug")
    } }
    compileOptions { sourceCompatibility = JavaVersion.VERSION_17; targetCompatibility = JavaVersion.VERSION_17 }
    lint { checkReleaseBuilds = false }
}
dependencies {
    implementation(platform("androidx.compose:compose-bom:2025.10.01"))
    implementation("androidx.compose.foundation:foundation")
    implementation("androidx.activity:activity-compose:1.10.0")
}
