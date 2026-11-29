//
//  WatchHoldTimerView.swift
//  Kraftli Timers Watch App
//
//  Hold timer view optimized for watchOS.
//

import SwiftUI

/// The Hold face of `WatchWorkoutScreen`: the time remaining, nothing to count (UC-0017).
/// A tap on the metrics does nothing; pausing is on the controls page, as for EMOM.
struct WatchHoldTimerView: View {
    @State private var timerModel: HoldTimerModel
    private let timer: TimerPresentation

    init(_ timer: TimerPresentation) {
        self.timer = timer
        self.timerModel = HoldTimerModel(
            totalDuration: timer.config.totalDuration ?? 0,
            timerProvider: FoundationTimerProvider(),
            feedbackProvider: SilentFeedback()
        )
    }

    private var isCompleted: Bool { timerModel.isCompleted }

    var body: some View {
        WatchWorkoutScreen(model: timerModel, timer: timer) {
            WatchMetricRow(
                value: isCompleted ? timerModel.totalDuration.formatted : timerModel.totalTimeRemaining.formatted,
                labelTop: "TOTAL",
                valueColor: isCompleted ? .green : TimerKind.hold.color
            )
        }
    }
}

#Preview {
    NavigationStack {
        WatchHoldTimerView(.preview(.hold, duration: 45))
    }
    .environment(WatchTimerRuntime.shared.sessionManager)
    .environment(WatchTimerRuntime.shared.timerSession)
    .environment(WatchTimerRuntime.shared.starter)
}
