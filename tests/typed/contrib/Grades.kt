package grades

import kotlin.math.roundToInt

/** One student and the marks so far. */
data class Student(
    val name: String,
    val marks: List<Int> = emptyList(),
) {
    val average: Int
        get() = marks.average().roundToInt()

    init {
        require(marks.all { it in 0..100 }) { "a mark is out of range" }
    }
}

sealed interface Result {
    data class Passed(
        val letter: Char,
    ) : Result

    data object Failed : Result
}

fun grade(student: Student): Result =
    when (student.average) {
        in 90..100 -> {
            Result.Passed('a')
        }

        in 70..89 -> {
            Result.Passed('b')
        }

        else -> {
            Result.Failed
        }
    }

fun main() {
    val students =
        listOf(
            Student("Ada", listOf(96, 88, 100)),
            Student(name = "Grace", marks = listOf(71, 74)),
        )
    students
        .filter { it.marks.isNotEmpty() }
        .sortedBy { it.name }
        .forEach { student ->
            val result = grade(student)
            if (result is Result.Passed) {
                println("${student.name}: ${result.letter}")
            } else {
                println("${student.name} failed")
            }
        }
    try {
        Student("Nobody", listOf(101))
    } catch (error: IllegalArgumentException) {
        println(error.message)
    }
}
