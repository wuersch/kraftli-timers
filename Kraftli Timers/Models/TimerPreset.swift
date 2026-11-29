//
//  TimerPreset.swift
//  Kraftli Timers
//
//  SwiftData model for timer presets.
//

import Foundation
import SwiftData

/// A persistable timer preset model.
@Model
final class TimerPreset {
    // MARK: - Persisted Properties
    // CloudKit requires default values for all non-optional attributes
    var id: UUID = UUID()
    var kindRawValue: String = TimerKind.emom.rawValue
    /// The workout's length; 0 for For Time, which has no duration (ADR-0010).
    var durationInterval: TimeInterval = 20 * 60
    var targetReps: Int?
    var sortOrder: Int = 0

    /// Exercise ID for looking up exercise details from ExerciseRepository.
    /// This replaces the SwiftData relationship to avoid CloudKit sync issues.
    var exerciseId: UUID?

    // MARK: - Legacy relationship
    /// Unused since presets reference exercises by `exerciseId`. Kept because the store
    /// syncs with CloudKit, where schema changes must be additive (ADR-0008).
    var exercise: Exercise?

    // MARK: - Computed Properties
    var kind: TimerKind {
        TimerKind(rawValue: kindRawValue) ?? .emom
    }

    /// Look up exercise details from the in-memory repository.
    /// Returns nil if no exerciseId is set or exercise not found.
    var exerciseInfo: ExerciseInfo? {
        exerciseId.flatMap { ExerciseRepository.exercise(byId: $0) }
    }

    var primaryText: String {
        switch kind {
        case .emom, .amrap, .hold:
            "\(kind.rawValue)\(UISeparator.dot)\(durationInterval.durationText)"
        case .forTime:
            kind.rawValue
        }
    }

    var secondaryText: String {
        var parts: [String] = []
        if let exerciseName = exerciseInfo?.name {
            parts.append(exerciseName)
        }
        if let reps = targetReps {
            parts.append("\(reps) Reps")
        }
        return parts.joined(separator: UISeparator.dot)
    }

    /// Duration of each interval for EMOM timers (total duration / reps).
    /// Returns 60 seconds as default if reps is not set.
    var intervalDuration: TimeInterval {
        guard let reps = targetReps, reps > 0 else {
            return 60
        }
        return durationInterval / Double(reps)
    }

    // MARK: - Constants

    /// Allowed and default rep counts for For Time presets (UC-0006).
    static let forTimeRepsRange = 1...999
    static let defaultForTimeReps = 100

    /// Minimum allowed interval duration in seconds.
    static let minimumIntervalDuration: TimeInterval = 3

    /// Calculates maximum reps for a given duration based on minimum interval.
    static func maximumReps(forDuration duration: TimeInterval) -> Int {
        max(1, Int(duration / minimumIntervalDuration))
    }

    // MARK: - Initialization

    /// Creates a new preset with an exercise ID (preferred for new code).
    init(
        id: UUID = UUID(),
        kind: TimerKind,
        durationInterval: TimeInterval,
        targetReps: Int? = nil,
        sortOrder: Int = 0,
        exerciseId: UUID? = nil
    ) {
        switch kind {
        case .emom:
            precondition(targetReps != nil, "EMOM presets require targetReps")
            precondition(durationInterval > 0, "durationInterval must be positive")
        case .amrap:
            precondition(durationInterval > 0, "durationInterval must be positive")
        case .hold:
            precondition(targetReps == nil, "Hold presets have no reps")
            precondition(durationInterval > 0, "durationInterval must be positive")
        case .forTime:
            precondition(targetReps != nil, "For Time presets require targetReps")
            precondition(durationInterval == 0, "For Time presets have no duration")
        }
        if let reps = targetReps {
            precondition(reps > 0, "targetReps must be positive")
        }

        self.id = id
        self.kindRawValue = kind.rawValue
        self.durationInterval = durationInterval
        self.targetReps = targetReps
        self.sortOrder = sortOrder
        self.exerciseId = exerciseId
    }
}

// MARK: - Content Identity

extension TimerPreset {
    /// The fields that make two presets *semantically* identical — same timer
    /// type, duration, reps, and exercise. Deliberately excludes `id` and
    /// `sortOrder`: two presets with different UUIDs or list positions but the
    /// same content are "equal" and should be deduplicated to one.
    ///
    /// This is the Swift-idiomatic equivalent of overriding `equals`/`hashCode`
    /// over the defining fields. It lives in a separate value type rather than
    /// on `TimerPreset` itself: `TimerPreset` is a `@Model` reference type whose
    /// synthesized object identity SwiftData and SwiftUI (`@Query`, `ForEach`)
    /// rely on for diffing — overriding its `Equatable`/`Hashable` would break that.
    struct ContentIdentity: Hashable {
        let kindRawValue: String
        let durationInterval: TimeInterval
        let targetReps: Int?
        let exerciseId: UUID?
    }

    var contentIdentity: ContentIdentity {
        ContentIdentity(
            kindRawValue: kindRawValue,
            durationInterval: durationInterval,
            targetReps: targetReps,
            exerciseId: exerciseId
        )
    }
}

