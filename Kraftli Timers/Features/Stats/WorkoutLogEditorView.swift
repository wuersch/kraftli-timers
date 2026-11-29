//
//  WorkoutLogEditorView.swift
//  Kraftli Timers
//
//  Editor sheet for modifying workout log metrics.
//

import SwiftUI

/// A minimal editor for workout logs.
///
/// Displays read-only workout metadata (date, exercise, duration, timer kind)
/// with an editable picker for the relevant metric based on timer type:
/// - EMOM, For Time: reps completed
/// - AMRAP: rounds completed
/// - Hold: nothing; the sheet is read-only (UC-0009 extension 2a)
struct WorkoutLogEditorView: View {
    @Environment(\.dismiss) private var dismiss

    let workout: WorkoutLog

    @State private var editableValue: Int

    /// The count a workout's kind records, which is the one thing that can be corrected.
    ///
    /// One enum instead of a `switch` over the kind in every place that needs the
    /// label, the range or the stored value: a kind is mapped to its metric once, and a
    /// kind without one (Hold) simply has `nil`.
    private enum Metric {
        case reps, rounds

        init?(kind: TimerKind) {
            switch kind {
            case .emom, .forTime: self = .reps
            case .amrap: self = .rounds
            case .hold: return nil
            }
        }

        var label: String {
            switch self {
            case .reps: "Reps Completed"
            case .rounds: "Rounds Completed"
            }
        }

        var range: ClosedRange<Int> {
            switch self {
            case .reps: 1...999
            case .rounds: 1...99
            }
        }

        func storedValue(of workout: WorkoutLog) -> Int? {
            switch self {
            case .reps: workout.repsCompleted
            case .rounds: workout.roundsCompleted
            }
        }
    }

    /// `nil` for a Hold, which has nothing to correct.
    private let metric: Metric?

    init(workout: WorkoutLog) {
        self.workout = workout
        let metric = Metric(kind: workout.timerKind)
        self.metric = metric
        // Start inside the picker's range, even for a log without a stored value.
        let range = metric?.range ?? 1...1
        let storedValue = metric?.storedValue(of: workout) ?? range.lowerBound
        _editableValue = State(initialValue: min(max(storedValue, range.lowerBound), range.upperBound))
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Form {
                readOnlySection
                if let metric {
                    editableSection(for: metric)
                }
            }
            .navigationTitle(metric == nil ? "Workout" : "Edit Workout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel("Cancel")
                }

                if let metric {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            saveChanges(to: metric)
                        } label: {
                            Image(systemName: "checkmark")
                        }
                        .accessibilityLabel("Save changes")
                    }
                }
            }
        }
    }

    // MARK: - Sections

    private var readOnlySection: some View {
        Section {
            ReadOnlyRow(label: "Date", value: workout.formattedDate)
            ReadOnlyRow(label: "Time", value: workout.formattedTime)
            ReadOnlyRow(label: "Exercise", value: workout.exerciseName)
            ReadOnlyRow(label: "Duration", value: workout.formattedDuration)
            ReadOnlyRow(label: "Type", value: workout.timerKind.rawValue)
        }
    }

    private func editableSection(for metric: Metric) -> some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                Text(metric.label)
                    .font(.body)
                    .foregroundStyle(.primary)

                Picker(metric.label, selection: $editableValue) {
                    ForEach(metric.range, id: \.self) { value in
                        Text("\(value)").tag(value)
                    }
                }
                .pickerStyle(.wheel)
                .labelsHidden()
            }
        }
    }

    // MARK: - Actions

    private func saveChanges(to metric: Metric) {
        switch metric {
        case .reps:
            workout.repsCompleted = editableValue
        case .rounds:
            workout.roundsCompleted = editableValue
        }
        dismiss()
    }
}

// MARK: - Read-Only Row

private struct ReadOnlyRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Previews

#Preview("EMOM Workout") {
    WorkoutLogEditorView(
        workout: WorkoutLog(
            exerciseName: "6-Count Burpees",
            timerKind: .emom,
            durationSeconds: 1200,
            repsCompleted: 100
        )
    )
}

#Preview("Hold Workout") {
    WorkoutLogEditorView(
        workout: WorkoutLog(
            exerciseName: "Plank",
            timerKind: .hold,
            durationSeconds: 45
        )
    )
}

#Preview("AMRAP Workout") {
    WorkoutLogEditorView(
        workout: WorkoutLog(
            exerciseName: "Pull-ups",
            timerKind: .amrap,
            durationSeconds: 900,
            roundsCompleted: 15
        )
    )
}
