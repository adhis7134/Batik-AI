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
subprojects {
    // Samakan JVM target Kotlin dengan JVM target Java di tiap modul plugin
    val proj = this
    tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinJvmCompile>().configureEach {
        val kotlinTask = this
        compilerOptions {
            jvmTarget.set(proj.provider {
                val javaTaskName = kotlinTask.name
                    .replace("Kotlin", "JavaWithJavac")
                val javaTask = proj.tasks.findByName(javaTaskName) as? JavaCompile
                val target = javaTask?.targetCompatibility ?: "17"
                org.jetbrains.kotlin.gradle.dsl.JvmTarget.fromTarget(target)
            })
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
