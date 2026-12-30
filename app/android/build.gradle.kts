allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
// Flutter 3.50 的默认打包范围包含全部 ABI。应用和媒体插件在 AGP 完成 DSL
// 配置时采用同一份目标列表，拆分 APK 的应用由 Flutter 配置 splits。
val abis = mapOf(
    "android-arm" to "armeabi-v7a",
    "android-arm64" to "arm64-v8a",
    "android-x64" to "x86_64",
)
val requestedAbis = providers.gradleProperty("target-platform")
    .orElse(abis.keys.joinToString(",")).get().split(",").map(abis::getValue)

if (providers.gradleProperty("split-per-abi").orNull != "true") {
    project(":app") {
        pluginManager.withPlugin("com.android.application") {
            extensions.getByType<com.android.build.api.variant.ApplicationAndroidComponentsExtension>()
                .finalizeDsl { it.defaultConfig.ndk.abiFilters.apply { clear(); addAll(requestedAbis) } }
        }
    }
}
project(":media_codec") {
    pluginManager.withPlugin("com.android.library") {
        extensions.getByType<com.android.build.api.variant.LibraryAndroidComponentsExtension>()
            .finalizeDsl { it.defaultConfig.ndk.abiFilters.apply { clear(); addAll(requestedAbis) } }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
