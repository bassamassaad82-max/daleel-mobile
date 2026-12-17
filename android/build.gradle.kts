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
subprojects {
    project.evaluationDependsOn(":app")
}

// Belt-and-suspenders fix for plugin subprojects (geocoding_android,
// geolocator_android, etc.) reporting "currently compiled against android-33"
// even after :app's own compileSdk was raised to 36. Those plugin modules
// come from Flutter's pub cache and read `flutter.compileSdkVersion`, a value
// computed by the Flutter Gradle plugin itself - independent of :app's
// explicit `compileSdk = 36` override, which only applies to the :app module.
// This forces every Android library/application subproject to compile
// against API 36 no matter what flutter.compileSdkVersion resolves to.
fun Project.forceCompileSdk36() {
    val androidExt = extensions.findByName("android") ?: return
    // Reflection instead of a typed cast: the exact Android Gradle Plugin
    // extension class/interface shape (LibraryExtension, CommonExtension,
    // generic-vs-non-generic, etc.) varies across AGP versions and this
    // project's installed AGP doesn't match any single typed API cleanly.
    // Calling setCompileSdkVersion(Int) reflectively works regardless.
    try {
        val method = androidExt.javaClass.methods.firstOrNull {
            it.name == "setCompileSdkVersion" && it.parameterTypes.size == 1 &&
                (it.parameterTypes[0] == Int::class.java || it.parameterTypes[0] == Integer::class.java)
        }
        method?.invoke(androidExt, 36)
    } catch (e: Exception) {
        logger.warn("Could not force compileSdk=36 on subproject '${project.name}': ${e.message}")
    }
}

subprojects {
    // :app is forced to evaluate first by evaluationDependsOn(":app") above,
    // so by the time this block runs for :app, calling afterEvaluate on it
    // throws ("project is already evaluated"). Configure immediately for
    // already-evaluated projects, and defer via afterEvaluate for the rest
    // (plugin subprojects, whose `android {}` block isn't populated yet).
    if (state.executed) {
        forceCompileSdk36()
    } else {
        afterEvaluate { forceCompileSdk36() }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
