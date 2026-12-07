import Foundation

enum GradeError: Error {
    case empty
    case outOfRange(mark: Int)
}

/// One student and the marks so far.
struct Student: Codable {
    let name: String
    var marks: [Int] = []

    var average: Int {
        get throws {
            guard !marks.isEmpty else {
                throw GradeError.empty
            }
            return marks.reduce(0, +) / marks.count
        }
    }

    func letter() throws -> Character {
        switch try average {
        case 90...100:
            return "a"
        case 70..<90:
            return "b"
        default:
            return "f"
        }
    }
}

protocol Report {
    associatedtype Line
    func lines(for students: [Student]) -> [Line]
}

final class TextReport: Report {
    private let width: Int

    init(width: Int = 10) {
        self.width = width
    }

    func lines(for students: [Student]) -> [String] {
        students
            .filter { !$0.marks.isEmpty }
            .sorted { $0.name < $1.name }
            .map { student in
                let average = (try? student.average) ?? 0
                return student.name + ": " + String(average)
            }
    }
}

let students = [
    Student(name: "Ada", marks: [96, 88, 100]),
    Student(
        name: "Grace",
        marks: [71, 74]
    ),
]

do {
    for student in students {
        if let last = student.marks.last, last > 90 {
            print(student.name, "ends well")
        } else {
            try print(student.letter())
        }
    }
} catch let GradeError.outOfRange(mark) {
    print(mark, "is out of range")
} catch {
    print(error)
}
