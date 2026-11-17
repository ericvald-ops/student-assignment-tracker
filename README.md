<img src="docs/icon.png" width="128" alt="Student Assignment Tracker app icon: a white checklist notebook with a graduation cap on a green background" align="right" />

# Student Assignment Tracker

An iOS app for college students to keep track of assignments, exams and their weekly class schedule in one place. Built with SwiftUI and SwiftData. Everything is stored on the device, so there's no account, server or network access.

## Features

**Assignments**
- Add assignments with a course, due date and optional notes
- Filter by All, Upcoming or Completed
- Check off assignments, with a bounce animation and haptic feedback
- Overdue assignments are flagged in red
- A progress bar shows how many you've finished, with an "all caught up" state at 100%
- Swipe to delete

**Exams**
- Add exams with a date, study notes and an expected difficulty from 1 to 5
- Change the difficulty later; labels are color-coded from green (easy) to red (very hard)
- Past exams are hidden unless you turn them on

**Class schedule**
- Add a class once and repeat it on any weekdays
- Classes for each day are sorted by start time and show the room
- Check off today's classes as you attend them; the check-off resets each day
- End time is checked to make sure it's after the start time

**Profile**
- First-run setup asks for your first name and school
- "Log out" returns to a welcome screen while your data stays on the device

## How it's built

| Layer | Approach |
|---|---|
| UI | SwiftUI: `NavigationStack`, `List`, `Form`, `DisclosureGroup`, segmented pickers |
| Storage | SwiftData with four `@Model` types: `StudentProfile`, `Assignment`, `Exam`, `ScheduledClass` |
| Queries | `@Query` with sort descriptors, filtered by the current profile's `userId` |
| Dates | Refreshes "today" when the app becomes active and when the calendar day changes (`NSCalendarDayChanged`), so overdue and today-only states stay correct overnight |
| Errors | Every save is wrapped in `do/catch`; on failure the change is rolled back and an alert is shown |
| Accessibility | Completion buttons have VoiceOver labels that describe what tapping them will do |

### Files

```
StudentAssignmentTracker/
├── StudentAssignmentTrackerApp.swift   App entry point and SwiftData container
├── Item.swift                          Data models
├── ContentView.swift                   Setup, welcome, Home, assignment list and form
├── StudentTools.swift                  Exams, class schedule and their forms
├── AppTheme.swift                      Color palette (not used by the views yet)
└── Assets.xcassets/                    App icon
```

## Running it

Requires Xcode 15 or later and iOS 17 or later.

The repo uses [XcodeGen](https://github.com/yonaskolb/XcodeGen) to create the Xcode project, so there are no project files to cause merge conflicts:

```bash
brew install xcodegen
xcodegen generate
open StudentAssignmentTracker.xcodeproj
```

Then choose an iPhone simulator and press **⌘R**.

## Privacy

All data stays on the device in SwiftData's local store. The app makes no network requests and collects no analytics. "Log out" hides your data behind a welcome screen but doesn't encrypt or delete it, so anyone holding the unlocked phone can open the app.

## Roadmap

- Unit tests for the date logic (overdue, upcoming, today's classes)
- Due-date reminders with local notifications
- Edit existing assignments, exams and classes
- Apply the `AppTheme` palette, or remove it
- Rename `Item.swift` to `Models.swift`
- Add screenshots to this README
