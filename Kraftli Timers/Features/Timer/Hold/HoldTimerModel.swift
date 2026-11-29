//
//  HoldTimerModel.swift
//  Kraftli Timers
//
//  The model of a Hold timer (UC-0017).
//

import Foundation

/// Renders a Hold workout from a `TimerState` (ADR-006): the time remaining, nothing
/// else. Adopting states, ticking and completion come from `TimerModel`.
///
/// A Hold runs like an AMRAP without rounds. It still has a model of its own instead of
/// a flag on `AMRAPTimerModel`: every kind's model says what its workout records, and a
/// Hold must record neither rounds nor reps, not "0 rounds".
@Observable
final class HoldTimerModel: TimerModel {
    let totalDuration: TimeInterval
    let core: TimerRenderCore

    // MARK: - Displayed Values (derived from the core)

    @MainActor
    var totalTimeRemaining: TimeInterval {
        max(0, totalDuration - core.elapsed)
    }

    @MainActor
    var progress: Double {
        totalTimeRemaining / totalDuration
    }

    /// A time-boxed workout records its full duration; a Hold has no count to add.
    @MainActor
    var result: WorkoutResult {
        WorkoutResult(duration: totalDuration)
    }

    // MARK: - Initialization
    init(
        totalDuration: TimeInterval,
        timerProvider: TimerProvider,
        feedbackProvider: FeedbackProvider,
        now: @escaping () -> Date = { Date() }
    ) {
        self.totalDuration = totalDuration
        self.core = TimerRenderCore(timerProvider: timerProvider, feedbackProvider: feedbackProvider, now: now)
    }
}
