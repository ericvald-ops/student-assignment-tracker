import SwiftUI
import SwiftData

private func difficultyName(_ rating: Int) -> String {
    switch rating {
    case 1: return "Easy"
    case 2: return "Manageable"
    case 3: return "Moderate"
    case 4: return "Hard"
    default: return "Very Hard"
    }
}

private func difficultyColor(_ rating: Int) -> Color {
    switch rating {
    case 1...2: return .green
    case 3: return .orange
    default: return .red
    }
}

// Exams ordered by date.
struct ExamsView: View {
    let userId: UUID

    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase

    @Query(sort: \Exam.examDate)
    private var exams: [Exam]

    @State private var showPastExams = false
    @State private var showSaveError = false
    @State private var today = Calendar.current.startOfDay(for: Date())

    private var displayedExams: [Exam] {
        exams.filter {
            $0.userId == userId &&
            (showPastExams || $0.examDate >= today)
        }
    }

    var body: some View {
        List {
            Section {
                Toggle("Include past exams", isOn: $showPastExams)
            }

            Section("Exams") {
                if displayedExams.isEmpty {
                    Text("No exams to show. Add one below.")
                        .foregroundStyle(.secondary)
                }

                ForEach(displayedExams) { exam in
                    DisclosureGroup {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(
                                exam.notes.isEmpty
                                ? "No study notes added."
                                : exam.notes
                            )
                            .foregroundStyle(.secondary)

                            Picker(
                                "Difficulty",
                                selection: Binding(
                                    get: { exam.difficulty },
                                    set: { newValue in
                                        exam.difficulty = newValue
                                        saveChanges()
                                    }
                                )
                            ) {
                                ForEach(1...5, id: \.self) { rating in
                                    Text(
                                        "\(rating) — \(difficultyName(rating))"
                                    )
                                    .tag(rating)
                                }
                            }
                        }
                        .padding(.vertical, 6)
                    } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(exam.examName)
                                .font(.headline)

                            Text(exam.courseName)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)

                            Label(
                                exam.examDate.formatted(
                                    date: .abbreviated,
                                    time: .omitted
                                ),
                                systemImage: "calendar"
                            )
                            .font(.caption)

                            Text(
                                "\(exam.difficulty)/5 • \(difficultyName(exam.difficulty))"
                            )
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(
                                difficultyColor(exam.difficulty)
                            )
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                difficultyColor(exam.difficulty)
                                    .opacity(0.1),
                                in: Capsule()
                            )
                        }
                        .padding(.vertical, 4)
                    }
                }
                .onDelete(perform: deleteExams)
            }

            Section {
                NavigationLink {
                    AddExamView(userId: userId)
                } label: {
                    Label("Add Exam", systemImage: "plus.circle.fill")
                        .foregroundStyle(.green)
                }
            }
        }
        .navigationTitle("Exams")
        .onAppear {
            refreshDate()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                refreshDate()
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: .NSCalendarDayChanged
            )
        ) { _ in
            refreshDate()
        }
        .alert("Could not save", isPresented: $showSaveError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your change could not be saved. Please try again.")
        }
    }

    private func refreshDate() {
        today = Calendar.current.startOfDay(for: Date())
    }

    private func saveChanges() {
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            showSaveError = true
        }
    }

    private func deleteExams(at offsets: IndexSet) {
        let visibleExams = displayedExams

        for index in offsets {
            modelContext.delete(visibleExams[index])
        }

        saveChanges()
    }
}

// Form for adding an exam.
struct AddExamView: View {
    let userId: UUID

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var examName = ""
    @State private var courseName = ""
    @State private var examDate = Date()
    @State private var difficulty = 3
    @State private var notes = ""
    @State private var showSaveError = false

    private var formIsValid: Bool {
        !examName.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty &&
        !courseName.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty
    }

    var body: some View {
        Form {
            Section("Exam Details") {
                TextField("Exam name", text: $examName)
                TextField("Course name", text: $courseName)

                DatePicker(
                    "Exam date",
                    selection: $examDate,
                    in: Calendar.current.startOfDay(for: Date())...,
                    displayedComponents: .date
                )
            }

            Section("Expected Difficulty") {
                Picker("Difficulty", selection: $difficulty) {
                    ForEach(1...5, id: \.self) { rating in
                        Text("\(rating)").tag(rating)
                    }
                }
                .pickerStyle(.segmented)

                Text("\(difficulty)/5 — \(difficultyName(difficulty))")
                    .fontWeight(.semibold)
                    .foregroundStyle(difficultyColor(difficulty))

                Text("1 is easiest. 5 is hardest.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Study Notes") {
                TextField(
                    "Topics to review or reminders",
                    text: $notes,
                    axis: .vertical
                )
                .lineLimit(3...6)
            }
        }
        .navigationTitle("Add Exam")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") {
                    dismiss()
                }
            }

            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    saveExam()
                }
                .disabled(!formIsValid)
            }
        }
        .alert("Could not save", isPresented: $showSaveError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your exam could not be saved. Please try again.")
        }
    }

    private func saveExam() {
        let exam = Exam(
            userId: userId,
            examName: examName.trimmingCharacters(
                in: .whitespacesAndNewlines
            ),
            courseName: courseName.trimmingCharacters(
                in: .whitespacesAndNewlines
            ),
            examDate: examDate,
            difficulty: difficulty,
            notes: notes.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        )

        modelContext.insert(exam)

        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            showSaveError = true
        }
    }
}

// Weekly schedule with completion tracking for today.
struct ScheduleView: View {
    let userId: UUID

    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase

    @Query private var classes: [ScheduledClass]

    @State private var selectedDay = Calendar.current.component(
        .weekday,
        from: Date()
    )
    @State private var now = Date()
    @State private var showSaveError = false
    @State private var celebrationCount = 0

    // Calendar weekday numbers: Sunday = 1, Monday = 2, etc.
    private let dayNumbers = [2, 3, 4, 5, 6, 7, 1]
    private let dayNames = [
        "Sunday", "Monday", "Tuesday", "Wednesday",
        "Thursday", "Friday", "Saturday"
    ]

    private var todayNumber: Int {
        Calendar.current.component(.weekday, from: now)
    }

    private var viewingToday: Bool {
        selectedDay == todayNumber
    }

    private var displayedClasses: [ScheduledClass] {
        classes.filter {
            $0.userId == userId && $0.weekday == selectedDay
        }
        .sorted { $0.startMinutes < $1.startMinutes }
    }

    private var completedCount: Int {
        displayedClasses.filter { $0.isCompleted(on: now) }.count
    }

    var body: some View {
        List {
            Section {
                Picker("Day", selection: $selectedDay) {
                    ForEach(dayNumbers, id: \.self) { day in
                        Text(dayNames[day - 1]).tag(day)
                    }
                }

                if viewingToday {
                    Text(
                        "\(completedCount) of \(displayedClasses.count) classes completed today"
                    )
                    .font(.subheadline)
                    .foregroundStyle(.green)
                } else {
                    Text("You can check off classes on their scheduled day.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section(viewingToday ? "Today's Classes" : "Classes") {
                if displayedClasses.isEmpty {
                    Text("No classes scheduled for this day.")
                        .foregroundStyle(.secondary)
                }

                ForEach(displayedClasses) { scheduledClass in
                    HStack(alignment: .top, spacing: 12) {
                        if viewingToday {
                            Button {
                                toggleClass(scheduledClass)
                            } label: {
                                Image(
                                    systemName:
                                        scheduledClass.isCompleted(on: now)
                                        ? "checkmark.circle.fill"
                                        : "circle"
                                )
                                .font(.title2)
                                .foregroundStyle(.green)
                            }
                            .buttonStyle(.borderless)
                            .accessibilityLabel(
                                scheduledClass.isCompleted(on: now)
                                ? "Mark \(scheduledClass.courseName) incomplete"
                                : "Mark \(scheduledClass.courseName) complete"
                            )
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text(scheduledClass.courseName)
                                .font(.headline)
                                .strikethrough(
                                    viewingToday &&
                                    scheduledClass.isCompleted(on: now)
                                )

                            Text(
                                "\(scheduledClass.startTime.formatted(date: .omitted, time: .shortened)) – \(scheduledClass.endTime.formatted(date: .omitted, time: .shortened))"
                            )
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                            if !scheduledClass.room.isEmpty {
                                Label(
                                    scheduledClass.room,
                                    systemImage: "mappin.and.ellipse"
                                )
                                .font(.caption)
                                .foregroundStyle(.green)
                            }

                            if viewingToday &&
                                scheduledClass.isCompleted(on: now) {
                                Text("Done for today!")
                                    .font(.caption)
                                    .foregroundStyle(.green)
                            }
                        }
                    }
                    .padding(.vertical, 6)
                }
                .onDelete(perform: deleteClasses)
            }

            Section {
                NavigationLink {
                    AddClassView(userId: userId)
                } label: {
                    Label("Add Class", systemImage: "plus.circle.fill")
                        .foregroundStyle(.green)
                }
            }
        }
        .navigationTitle("Class Schedule")
        .sensoryFeedback(.success, trigger: celebrationCount)
        .onAppear {
            refreshDate()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                refreshDate()
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(
                for: .NSCalendarDayChanged
            )
        ) { _ in
            refreshDate()
        }
        .alert("Could not save", isPresented: $showSaveError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your schedule change could not be saved. Please try again.")
        }
    }

    private func refreshDate() {
        let wasViewingToday = viewingToday
        now = Date()

        if wasViewingToday {
            selectedDay = todayNumber
        }
    }

    private func toggleClass(_ scheduledClass: ScheduledClass) {
        let currentDate = Date()
        now = currentDate

        guard scheduledClass.weekday ==
                Calendar.current.component(.weekday, from: currentDate)
        else {
            return
        }

        let markingComplete = !scheduledClass.isCompleted(on: currentDate)

        withAnimation {
            scheduledClass.lastCompletedDate =
                markingComplete ? currentDate : nil
        }

        do {
            try modelContext.save()

            if markingComplete {
                celebrationCount += 1
            }
        } catch {
            modelContext.rollback()
            showSaveError = true
        }
    }

    private func deleteClasses(at offsets: IndexSet) {
        let visibleClasses = displayedClasses

        for index in offsets {
            modelContext.delete(visibleClasses[index])
        }

        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            showSaveError = true
        }
    }
}

// Add a repeating class to one or more weekdays.
struct AddClassView: View {
    let userId: UUID

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var courseName = ""
    @State private var room = ""
    @State private var selectedDays: Set<Int> = []
    @State private var showSaveError = false

    @State private var startTime = Calendar.current.date(
        from: DateComponents(year: 2001, month: 1, day: 1, hour: 9)
    ) ?? Date()

    @State private var endTime = Calendar.current.date(
        from: DateComponents(year: 2001, month: 1, day: 1, hour: 10)
    ) ?? Date()

    private let dayNumbers = [2, 3, 4, 5, 6, 7, 1]
    private let dayNames = [
        "Sunday", "Monday", "Tuesday", "Wednesday",
        "Thursday", "Friday", "Saturday"
    ]

    private func minutes(_ date: Date) -> Int {
        let calendar = Calendar.current
        return calendar.component(.hour, from: date) * 60
            + calendar.component(.minute, from: date)
    }

    private var timeIsValid: Bool {
        minutes(endTime) > minutes(startTime)
    }

    private var formIsValid: Bool {
        !courseName.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty &&
        !selectedDays.isEmpty &&
        timeIsValid
    }

    var body: some View {
        Form {
            Section("Class Details") {
                TextField("Course name", text: $courseName)
                TextField("Room or location (optional)", text: $room)
            }

            Section("Repeats Every Week") {
                ForEach(dayNumbers, id: \.self) { day in
                    Toggle(
                        dayNames[day - 1],
                        isOn: Binding(
                            get: { selectedDays.contains(day) },
                            set: { selected in
                                if selected {
                                    selectedDays.insert(day)
                                } else {
                                    selectedDays.remove(day)
                                }
                            }
                        )
                    )
                }
            }

            Section("Class Time") {
                DatePicker(
                    "Starts",
                    selection: $startTime,
                    displayedComponents: .hourAndMinute
                )

                DatePicker(
                    "Ends",
                    selection: $endTime,
                    displayedComponents: .hourAndMinute
                )

                if !timeIsValid {
                    Text("End time must be after start time.")
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle("Add Class")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") {
                    dismiss()
                }
            }

            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    saveClasses()
                }
                .disabled(!formIsValid)
            }
        }
        .alert("Could not save", isPresented: $showSaveError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your class could not be saved. Please try again.")
        }
    }

    private func saveClasses() {
        for day in selectedDays.sorted() {
            let scheduledClass = ScheduledClass(
                userId: userId,
                courseName: courseName.trimmingCharacters(
                    in: .whitespacesAndNewlines
                ),
                weekday: day,
                startTime: startTime,
                endTime: endTime,
                room: room.trimmingCharacters(
                    in: .whitespacesAndNewlines
                )
            )

            modelContext.insert(scheduledClass)
        }

        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            showSaveError = true
        }
    }
}
