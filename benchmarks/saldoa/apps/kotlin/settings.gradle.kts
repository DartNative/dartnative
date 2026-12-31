pluginManagement { repositories { google(); mavenCentral(); gradlePluginPortal() } }
plugins {
    id("com.android.application") version "9.2.1" apply false
    id("org.jetbrains.kotlin.plugin.compose") version "2.2.20" apply false
}
dependencyResolutionManagement { repositories { google(); mavenCentral() } }
include(":compose", ":views")
