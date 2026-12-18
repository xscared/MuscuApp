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

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

// CI: remonter la cause d'échec en annotation GitHub (logs non publics)
gradle.buildFinished {
    val e = failure
    if (e != null) {
        var cause: Throwable? = e
        while (cause != null) {
            println("::error::BUILDFAIL " + (cause.message ?: cause.toString()).replace("\n", " | "))
            cause = cause.cause
        }
    }
}
