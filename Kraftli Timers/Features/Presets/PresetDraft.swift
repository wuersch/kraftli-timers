//
//  PresetDraft.swift
//  Kraftli Timers
//
//  The values a preset editor works on, with the rules for editing and saving them.
//  Shared by the iPhone and Watch editors.
//

import Foundation
import SwiftData

/// A timer preset while it is being edited.
///
/// A value type: the editor keeps one in `@State`, binds its controls to the fields and
/// nothing reaches the stored `TimerPreset` until `save` is called. Cancelling simply
/// drops the draft.
struct PresetDraft: Equatable {
    /// The duration offered for a new preset, and for a For Time preset (which stores
    /// none) when its kind is switched to a time-boxed one.
    static let defaultDurationMinutes = 20

    /// A Hold lasts seconds rather than minutes: 10 s to 10 min in steps of 5 s (UC-0006).
    static let holdSecondsRange = 10...600
    static let holdSecondsStep = 5
    static let defaultHoldSeconds = 60

    var kind: TimerKind
    var exerciseId: UUID?
    /// The duration of an EMOM or AMRAP. Kept apart from `holdSeconds`, so switching the
    /// kind to Hold and back doesn't lose it.
    var durationMinutes: Int
    /// EMOM: one rep per interval. For Time: the target. Unused for AMRAP and Hold.
    var targetReps: Int
    /// The duration of a Hold.
    var holdSeconds: Int

    /// A draft for a new preset.
    init(
        kind: TimerKind = .emom,
        exerciseId: UUID? = nil,
        durationMinutes: Int = PresetDraft.defaultDurationMinutes,
        targetReps: Int = TimerPreset.defaultForTimeReps,
        holdSeconds: Int = PresetDraft.defaultHoldSeconds
    ) {
        self.kind = kind
        self.exerciseId = exerciseId
        self.durationMinutes = durationMinutes
        self.targetReps = targetReps
        self.holdSeconds = holdSeconds
    }

    /// A draft for editing `preset`.
    init(preset: TimerPreset) {
        self.init(
            kind: preset.kind,
            exerciseId: preset.exerciseId,
            storedDuration: preset.durationInterval,
            storedReps: preset.targetReps
        )
    }

    /// A draft from a timer's stored values. Whatever the kind doesn't store (a Hold has
    /// no minutes, a For Time no duration at all, an AMRAP no reps) gets its default, so
    /// the editor has something to offer when the kind is switched.
    init(kind: TimerKind, exerciseId: UUID?, storedDuration: TimeInterval, storedReps: Int?) {
        let isHold = kind == .hold
        self.init(
            kind: kind,
            exerciseId: exerciseId,
            durationMinutes: !isHold && storedDuration > 0
                ? Int(storedDuration / 60)
                : PresetDraft.defaultDurationMinutes,
            targetReps: storedReps ?? TimerPreset.defaultForTimeReps,
            holdSeconds: isHold
                ? min(max(Int(storedDuration), Self.holdSecondsRange.lowerBound), Self.holdSecondsRange.upperBound)
                : PresetDraft.defaultHoldSeconds
        )
    }

    // MARK: - Derived values

    /// The chosen exercise; while none is chosen, the library's first one that fits the kind.
    var selectedExercise: ExerciseInfo? {
        guard let exerciseId else {
            return ExerciseRepository.all.first { Self.lists($0, for: kind) }
        }
        return ExerciseRepository.exercise(byId: exerciseId)
    }

    var duration: TimeInterval {
        TimeInterval(kind == .hold ? holdSeconds : durationMinutes * 60)
    }

    /// EMOM caps the reps by the duration; For Time allows 1–999.
    var repsRange: ClosedRange<Int> {
        kind == .forTime
            ? TimerPreset.forTimeRepsRange
            : 1...TimerPreset.maximumReps(forDuration: duration)
    }

    /// The length of one EMOM interval, for display.
    var intervalDuration: TimeInterval {
        guard targetReps > 0 else { return 0 }
        return duration / Double(targetReps)
    }

    // MARK: - Holds

    /// The pairing rule (UC-0006): the kind is Hold exactly when the exercise is a hold,
    /// such as a plank. A hold has no reps to count, and a Hold timer counts none.
    /// A timer without an exercise combines with every kind.
    static func canCombine(_ kind: TimerKind, with exercise: ExerciseInfo?) -> Bool {
        guard let exercise else { return true }
        return (kind == .hold) == exercise.isHold
    }

    /// Whether the exercise picker lists `exercise` while the kind is `kind` (UC-0007
    /// extension 1b). Wider than `canCombine`: the holds stay listed under every kind,
    /// because choosing one is how the athlete gets to Hold.
    static func lists(_ exercise: ExerciseInfo, for kind: TimerKind) -> Bool {
        kind != .hold || exercise.isHold
    }

    /// Whether the editor offers `exercise` for the chosen kind. The current exercise
    /// always stays offered, so a timer saved before the rule existed can still be shown.
    func offers(_ exercise: ExerciseInfo) -> Bool {
        exercise.id == exerciseId || Self.lists(exercise, for: kind)
    }

    // MARK: - Editing

    /// Chooses an exercise, and with a hold also the kind Hold (UC-0006 extension 3f).
    ///
    /// The editors call this and `chooseKind` instead of setting `exerciseId` and `kind`
    /// directly, which keeps the pair valid. A timer saved before the rule existed (an
    /// EMOM with a plank) is only brought in line once one of the two is chosen anew.
    mutating func chooseExercise(_ id: UUID?, in library: [ExerciseInfo] = ExerciseRepository.all) {
        exerciseId = id
        guard let exercise = library.first(where: { $0.id == id }) else { return }
        if exercise.isHold {
            kind = .hold
        } else if kind == .hold {
            kind = .emom
        }
        clampTargetReps()
    }

    /// Chooses a kind. If the exercise doesn't fit it, the library's first one that does
    /// takes its place: the first hold for Hold, the first exercise counted in reps for
    /// the other kinds (UC-0006 extensions 3g, 3h).
    mutating func chooseKind(_ newKind: TimerKind, in library: [ExerciseInfo] = ExerciseRepository.all) {
        guard newKind != kind else { return }
        kind = newKind
        let exercise = library.first { $0.id == exerciseId }
        if !Self.canCombine(newKind, with: exercise),
           let match = library.first(where: { Self.canCombine(newKind, with: $0) }) {
            exerciseId = match.id
        }
        clampTargetReps()
    }

    /// Keeps the reps within the current kind's range. Call after the duration or the
    /// kind changed: switching from For Time (up to 999) to EMOM may exceed the cap.
    mutating func clampTargetReps() {
        // A kind without reps keeps the value untouched for when the kind is switched back.
        guard kind.hasTargetReps else { return }
        targetReps = min(max(targetReps, repsRange.lowerBound), repsRange.upperBound)
    }

    /// Chooses the library's first exercise that fits the kind if none is chosen yet.
    mutating func selectDefaultExerciseIfNeeded() {
        if exerciseId == nil {
            exerciseId = selectedExercise?.id
        }
    }

    // MARK: - Saving

    /// The duration as it is stored: For Time has none.
    var storedDuration: TimeInterval {
        kind.hasFixedDuration ? duration : 0
    }

    /// The reps as they are stored: AMRAP and Hold have none.
    var storedReps: Int? {
        kind.hasTargetReps ? targetReps : nil
    }

    /// Writes the draft to `existingPreset`, or inserts a new preset at the end of
    /// `presets` when there is none.
    func save(editing existingPreset: TimerPreset?, in modelContext: ModelContext, after presets: [TimerPreset]) {
        if let existingPreset {
            existingPreset.kindRawValue = kind.rawValue
            existingPreset.durationInterval = storedDuration
            existingPreset.targetReps = storedReps
            existingPreset.exerciseId = exerciseId
        } else {
            modelContext.insert(TimerPreset(
                kind: kind,
                durationInterval: storedDuration,
                targetReps: storedReps,
                sortOrder: PresetMaintenance.nextSortOrder(after: presets),
                exerciseId: exerciseId
            ))
        }
    }
}
