plugins {
    id("com.android.application") apply false
    id("org.jetbrains.kotlin.android") apply false
}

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

    if (project.name != "app") {
        afterEvaluate {
            extensions.findByType(com.android.build.api.dsl.LibraryExtension::class.java)?.apply {
                if ((compileSdk ?: 0) < 36) {
                    compileSdk = 36
                }
            }
        }

        tasks.withType(org.jetbrains.kotlin.gradle.tasks.KotlinCompile::class.java).configureEach {
            val kotlinTaskName = name
            compilerOptions.jvmTarget.set(
                project.provider {
                    val javaTaskName = kotlinTaskName.replace("Kotlin", "JavaWithJavac")
                    val javaTask = project.tasks.findByName(javaTaskName) as? org.gradle.api.tasks.compile.JavaCompile
                        ?: project.tasks.withType(org.gradle.api.tasks.compile.JavaCompile::class.java).firstOrNull()
                    val rawTarget = javaTask?.targetCompatibility ?: "17"
                    val normalized = when (rawTarget) {
                        "8", "1.8" -> "1.8"
                        else -> rawTarget.removePrefix("1.")
                    }
                    org.jetbrains.kotlin.gradle.dsl.JvmTarget.fromTarget(normalized)
                }
            )
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
