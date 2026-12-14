pluginManagement {
    repositories { google(); mavenCentral(); gradlePluginPortal() }
    resolutionStrategy {
        eachPlugin {
            // Published Maven Central module is exactly the dependency of this
            // pinned KSP plugin marker. No alternate binary or repository.
            if (requested.id.id == "com.google.devtools.ksp") {
                require(requested.version == null || requested.version == "2.2.21-2.0.4") { "Review KSP version change" }
                useModule("com.google.devtools.ksp:symbol-processing-gradle-plugin:2.2.21-2.0.4")
            }
        }
    }
}
dependencyResolutionManagement { repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS); repositories { google(); mavenCentral() } }
rootProject.name = "FinPocket"
include(":app")
