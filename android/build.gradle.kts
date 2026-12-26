allprojects {
    repositories {
        google()
        mavenCentral()
    }
    // AGP's release lint crashes on JDK 17 inside video_player_android;
    // lint is not needed for assembling our release APK.
    tasks.configureEach {
        if (name.contains("lintVital")) enabled = false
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

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
