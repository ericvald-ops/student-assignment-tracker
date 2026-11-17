import Foundation
import SwiftData

@Model
final class StudentProfile {
    var userId: UUID
    var firstName: String
    var schoolName: String

    init(firstName: String, schoolName: String) {
        self.userId = UUID()
        self.firstName = firstName
        self.schoolName = schoolName
    }
}

@Model
final class Assignment {
    var assignmentId: UUID
    var userId: UUID
    var assignmentName: String
    var courseName: String
    var dueDate: Date
    var notes: String
    var isCompleted: Bool

    init(
        userId: UUID,
        assignmentName: String,
        courseName: String,
        dueDate: Date,
        notes: String
    ) {
        self.assignmentId = UUID()
        self.userId = userId
        self.assignmentName = assignmentName
        self.courseName = courseName
        self.dueDate = dueDate
        self.notes = notes
        self.isCompleted = false
    }

    var isOverdue: Bool {
        !isCompleted &&
        dueDate < Calendar.current.startOfDay(for: Date())
    }
}

@Model
final class Exam {
    var examId: UUID
    var userId: UUID
    var examName: String
    var courseName: String
    var examDate: Date
    var difficulty: Int
    var notes: String

    init(
        userId: UUID,
        examName: String,
        courseName: String,
        examDate: Date,
        difficulty: Int,
        notes: String
    ) {
        self.examId = UUID()
        self.userId = userId
        self.examName = examName
        self.courseName = courseName
        self.examDate = examDate
        self.difficulty = difficulty
        self.notes = notes
    }
}

@Model
final class ScheduledClass {
    var classId: UUID
    var userId: UUID
    var courseName: String
    var weekday: Int
    var startTime: Date
    var endTime: Date
    var room: String
    var lastCompletedDate: Date?

    init(
        userId: UUID,
        courseName: String,
        weekday: Int,
        startTime: Date,
        endTime: Date,
        room: String
    ) {
        self.classId = UUID()
        self.userId = userId
        self.courseName = courseName
        self.weekday = weekday
        self.startTime = startTime
        self.endTime = endTime
        self.room = room
        self.lastCompletedDate = nil
    }

    var startMinutes: Int {
        let calendar = Calendar.current
        return calendar.component(.hour, from: startTime) * 60
            + calendar.component(.minute, from: startTime)
    }

    func isCompleted(on date: Date) -> Bool {
        guard let completedDate = lastCompletedDate else {
            return false
        }

        return Calendar.current.isDate(
            completedDate,
            inSameDayAs: date
        )
    }
}
