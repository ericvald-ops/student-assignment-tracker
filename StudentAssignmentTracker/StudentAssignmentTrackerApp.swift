import SwiftUI
import SwiftData

@main
struct StudentAssignmentTrackerApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .tint(.green)
        }
        .modelContainer(
            for: [
                StudentProfile.self,
                Assignment.self,
                Exam.self,
                ScheduledClass.self
            ]
        )
    }
}
