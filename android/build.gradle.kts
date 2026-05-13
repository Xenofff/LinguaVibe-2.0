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
    afterEvaluate {
        val android = project.extensions.findByName("android") as? com.android.build.gradle.BaseExtension
        android?.apply {
            // Исправляем namespace, который вызывал первую ошибку
            if (namespace == null) {
                namespace = project.group.toString()
            }

            // ПРИНУДИТЕЛЬНО прокидываем версии SDK во все либы (включая Isar)
            compileSdkVersion(35) // Можно поставить 34 или 36, 35 сейчас оптимально
            buildToolsVersion("35.0.0")

            defaultConfig {
                minSdkVersion(21)
                targetSdkVersion(35)
            }
        }
    }
}
// ------------------------------------------

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}