//
//  HoldTimerModelTests.swift
//  Kraftli TimersTests
//
//  The model of a Hold timer (UC-0017).
//

import Testing
@testable import Kraftli_Timers

struct HoldTimerModelTests {

    private func model(seconds: Double = 45) -> HoldTimerModel {
        HoldTimerModel(
            totalDuration: seconds,
            timerProvider: MockTimerProvider(),
            feedbackProvider: SilentFeedback()
        )
    }

    @Test @MainActor func initialState_showsTheFullDuration() {
        let model = model()

        #expect(model.isRunning == false)
        #expect(model.totalTimeRemaining == 45)
        #expect(model.progress == 1)
    }

    /// A Hold has nothing to count: no "0 rounds", no reps (UC-0005).
    @Test @MainActor func result_isTheDuration_withNeitherRepsNorRounds() {
        #expect(model().result == WorkoutResult(duration: 45, reps: nil, rounds: nil))
    }
}
