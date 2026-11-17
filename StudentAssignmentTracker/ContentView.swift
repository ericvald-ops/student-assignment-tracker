import SwiftUI
import SwiftData

// Shows setup, the welcome screen, or Home.
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [StudentProfile]

    @AppStorage("isLoggedOut") private var isLoggedOut = false

    @State private var firstName = ""
    @State private var schoolName = ""
    @State private var showSaveError = false

    private var formIsValid: Bool {
        !firstName.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty &&
        !schoolName.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty
    }

    var body: some View {
        NavigationStack {
            if let profile = profiles.first {
                if isLoggedOut {
                    VStack(spacing: 20) {
                        Image(systemName: "graduationcap.fill")
                            .font(.system(size: 60))
                            .foregroundStyle(.green)

                        Text("Welcome back, \(profile.firstName)!")
                            .font(.title)
                            .bold()
                            .multilineTextAlignment(.center)

                        Text("Your saved work is ready.")
                            .foregroundStyle(.secondary)

                        Button {
                            isLoggedOut = false
                        } label: {
                            Text("Continue")
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding(30)
                    .navigationTitle("Welcome")
                } else {
                    HomeView(profile: profile)
                }
            } else {
                Form {
                    Section {
                        VStack(alignment: .leading, spacing: 12) {
                            Image(systemName: "graduationcap.fill")
                                .font(.largeTitle)
                                .foregroundStyle(.green)

                            Text("Let's get organized.")
                                .font(.title2)
                                .bold()

                            Text("Enter your information to get started.")
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 8)
                    }

                    Section("Your Information") {
                        TextField("First name", text: $firstName)
                            .textContentType(.givenName)
                            .textInputAutocapitalization(.words)

                        TextField("School name", text: $schoolName)
                            .textInputAutocapitalization(.words)
                    }

                    Section {
                        Button("Submit") {
                            saveProfile()
                        }
                        .disabled(!formIsValid)
                    }
                }
                .navigationTitle("Welcome")
            }
        }
        .alert("Could not save", isPresented: $showSaveError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your information could not be saved. Please try again.")
        }
    }

    private func saveProfile() {
        let profile = StudentProfile(
            firstName: firstName.trimmingCharacters(
                in: .whitespacesAndNewlines
            ),
            schoolName: schoolName.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        )

        modelContext.insert(profile)

        do {
            try modelContext.save()
            isLoggedOut = false
        } catch {
            modelContext.rollback()
            showSaveError = true
        }
    }
}

// Home screen with assignments and links to student tools.
struct HomeView: View {
    let profile: StudentProfile

    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase

    @AppStorage("isLoggedOut") private var isLoggedOut = false

    @Query(sort: \Assignment.dueDate)
    private var assignments: [Assignment]

    @State private var selectedFilter = "All"
    @State private var showSaveError = false
    @State private var showLogoutConfirmation = false
    @State private var today = Calendar.current.startOfDay(for: Date())

    private let filters = ["All", "Upcoming", "Completed"]

    private var userAssignments: [Assignment] {
        assignments.filter { $0.userId == profile.userId }
    }

    private var completedCount: Int {
        userAssignments.filter { $0.isCompleted }.count
    }

    private var progress: Double {
        guard !userAssignments.isEmpty else {
            return 0
        }

        return Double(completedCount) / Double(userAssignments.count)
    }

    private var filteredAssignments: [Assignment] {
        switch selectedFilter {
        case "Upcoming":
            return userAssignments.filter {
                !$0.isCompleted && $0.dueDate >= today
            }
        case "Completed":
            return userAssignments.filter { $0.isCompleted }
        default:
            return userAssignments
        }
    }

    var body: some View {
        List {
            Section {
                HStack {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Hi, \(profile.firstName)!")
                            .font(.title)
                            .bold()

                        Label(
                            profile.schoolName,
                            systemImage: "graduationcap.fill"
                        )
                        .foregroundStyle(.green)
                    }

                    Spacer()

                    Image(systemName: "books.vertical.fill")
                        .font(.largeTitle)
                        .foregroundStyle(.green)
                }
                .padding(.vertical, 8)
            }
            .listRowBackground(Color.green.opacity(0.08))

            Section("Your Progress") {
                VStack(alignment: .leading, spacing: 12) {
                    Text(
                        "\(completedCount) of \(userAssignments.count) assignments completed"
                    )
                    .fontWeight(.medium)

                    ProgressView(value: progress)
                        .tint(
                            progress == 1
                            ? Color.green
                            : Color.orange
                        )
                        .scaleEffect(y: 1.5)
                        .animation(
                            .easeInOut(duration: 0.4),
                            value: progress
                        )

                    Text("\(Int((progress * 100).rounded()))% complete")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if !userAssignments.isEmpty && progress == 1 {
                        Label(
                            "You're all caught up!",
                            systemImage: "checkmark.circle.fill"
                        )
                        .fontWeight(.semibold)
                        .foregroundStyle(.green)
                        .transition(.scale.combined(with: .opacity))
                    }
                }
                .padding(.vertical, 8)
            }

            Section {
                Picker("Filter assignments", selection: $selectedFilter) {
                    ForEach(filters, id: \.self) { filter in
                        Text(filter).tag(filter)
                    }
                }
                .pickerStyle(.segmented)
            }

            Section("Assignments") {
                if filteredAssignments.isEmpty {
                    Text(
                        userAssignments.isEmpty
                        ? "No assignments yet. Add one to get started."
                        : "No assignments in this filter."
                    )
                    .foregroundStyle(.secondary)
                } else {
                    ForEach(filteredAssignments) { assignment in
                        AssignmentRow(assignment: assignment) {
                            assignment.isCompleted.toggle()
                            saveChanges()
                        }
                    }
                    .onDelete(perform: deleteAssignments)
                }
            }

            Section("Your Tools") {
                NavigationLink {
                    AddAssignmentView(userId: profile.userId)
                } label: {
                    Label(
                        "Add Assignment",
                        systemImage: "plus.circle.fill"
                    )
                    .fontWeight(.semibold)
                    .foregroundStyle(.green)
                    .padding(.vertical, 4)
                }

                NavigationLink {
                    ExamsView(userId: profile.userId)
                } label: {
                    Label(
                        "Upcoming Exams",
                        systemImage: "doc.text.fill"
                    )
                    .fontWeight(.semibold)
                    .foregroundStyle(.green)
                    .padding(.vertical, 4)
                }

                NavigationLink {
                    ScheduleView(userId: profile.userId)
                } label: {
                    Label(
                        "Class Schedule",
                        systemImage: "calendar"
                    )
                    .fontWeight(.semibold)
                    .foregroundStyle(.green)
                    .padding(.vertical, 4)
                }
            }
        }
        .navigationTitle("Home")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showLogoutConfirmation = true
                } label: {
                    Label(
                        "Log Out",
                        systemImage: "rectangle.portrait.and.arrow.right"
                    )
                }
            }
        }
        .confirmationDialog(
            "Log out of the app?",
            isPresented: $showLogoutConfirmation,
            titleVisibility: .visible
        ) {
            Button("Log Out") {
                isLoggedOut = true
            }

            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Your profile and saved work will stay on this device.")
        }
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

    private func deleteAssignments(at offsets: IndexSet) {
        let displayedAssignments = filteredAssignments

        for index in offsets {
            modelContext.delete(displayedAssignments[index])
        }

        saveChanges()
    }
}

// One assignment with a completion animation.
struct AssignmentRow: View {
    let assignment: Assignment
    let toggleCompletion: () -> Void

    @State private var showNotes = false
    @State private var celebrationCount = 0

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Button {
                let markingComplete = !assignment.isCompleted

                withAnimation(
                    .spring(response: 0.4, dampingFraction: 0.6)
                ) {
                    toggleCompletion()
                }

                if markingComplete && assignment.isCompleted {
                    celebrationCount += 1
                }
            } label: {
                Image(
                    systemName: assignment.isCompleted
                    ? "checkmark.circle.fill"
                    : "circle"
                )
                .font(.title2)
                .foregroundStyle(.green)
                .symbolEffect(.bounce, value: celebrationCount)
                .padding(4)
            }
            .buttonStyle(.borderless)
            .sensoryFeedback(.success, trigger: celebrationCount)
            .accessibilityLabel(
                assignment.isCompleted
                ? "Mark \(assignment.assignmentName) incomplete"
                : "Mark \(assignment.assignmentName) complete"
            )

            DisclosureGroup(isExpanded: $showNotes) {
                Text(
                    assignment.notes.isEmpty
                    ? "No notes added."
                    : assignment.notes
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 6)
            } label: {
                VStack(alignment: .leading, spacing: 8) {
                    Text(assignment.assignmentName)
                        .font(.headline)
                        .foregroundStyle(
                            assignment.isCompleted
                            ? Color.secondary
                            : Color.primary
                        )
                        .strikethrough(assignment.isCompleted)

                    Text(assignment.courseName)
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.green)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(
                            Color.green.opacity(0.1),
                            in: Capsule()
                        )

                    Text(
                        "Due: \(assignment.dueDate.formatted(date: .abbreviated, time: .omitted))"
                    )
                    .font(.caption)
                    .foregroundStyle(
                        assignment.isOverdue
                        ? Color.red
                        : Color.secondary
                    )

                    if assignment.isCompleted {
                        Label("Completed!", systemImage: "sparkles")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundStyle(.green)
                            .transition(
                                .scale.combined(with: .opacity)
                            )
                    } else if assignment.isOverdue {
                        Label(
                            "Overdue",
                            systemImage: "exclamationmark.circle.fill"
                        )
                        .font(.caption)
                        .foregroundStyle(.red)
                    } else {
                        Label("In progress", systemImage: "clock")
                            .font(.caption)
                            .foregroundStyle(.green)
                    }
                }
            }
        }
        .padding(.vertical, 8)
        .listRowBackground(
            assignment.isCompleted
            ? Color.green.opacity(0.08)
            : Color(uiColor: .secondarySystemGroupedBackground)
        )
    }
}

// Form for adding an assignment.
struct AddAssignmentView: View {
    let userId: UUID

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var assignmentName = ""
    @State private var courseName = ""
    @State private var dueDate = Date()
    @State private var notes = ""
    @State private var showSaveError = false

    private var formIsValid: Bool {
        !assignmentName.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty &&
        !courseName.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty
    }

    var body: some View {
        Form {
            Section("Assignment Details") {
                TextField("Assignment name", text: $assignmentName)
                TextField("Course name", text: $courseName)

                DatePicker(
                    "Due date",
                    selection: $dueDate,
                    displayedComponents: .date
                )
            }

            Section("Notes (Optional)") {
                TextField(
                    "Add instructions or reminders",
                    text: $notes,
                    axis: .vertical
                )
                .lineLimit(3...6)
            }
        }
        .navigationTitle("Add Assignment")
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
                    saveAssignment()
                }
                .disabled(!formIsValid)
            }
        }
        .alert("Could not save", isPresented: $showSaveError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("The assignment could not be saved. Please try again.")
        }
    }

    private func saveAssignment() {
        let assignment = Assignment(
            userId: userId,
            assignmentName: assignmentName.trimmingCharacters(
                in: .whitespacesAndNewlines
            ),
            courseName: courseName.trimmingCharacters(
                in: .whitespacesAndNewlines
            ),
            dueDate: dueDate,
            notes: notes.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        )

        modelContext.insert(assignment)

        do {
            try modelContext.save()
            dismiss()
        } catch {
            modelContext.rollback()
            showSaveError = true
        }
    }
}

#Preview {
    ContentView()
        .tint(.green)
        .modelContainer(
            for: [
                StudentProfile.self,
                Assignment.self,
                Exam.self,
                ScheduledClass.self
            ],
            inMemory: true
        )
}
