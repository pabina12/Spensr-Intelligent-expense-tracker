

plugins {
    id("com.android.application") apply false
    id("com.android.library") apply false
    // Change "2.1.0" to "2.2.20" to match your environment
    id("org.jetbrains.kotlin.android") version "2.2.20" apply false
}
allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// Keep your custom build directory logic
val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.set(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.set(newSubprojectBuildDir)
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}