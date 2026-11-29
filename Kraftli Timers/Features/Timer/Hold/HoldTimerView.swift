//
//  HoldTimerView.swift
//  Kraftli Timers
//
//  The Hold face of the timer screen (UC-0017).
//

import SwiftUI

// MARK: - HoldTimerView

/// The Hold face of `TimerScreen`: one ring draining with the time, and the time
/// remaining in the center. There is nothing to count, so a tap pauses, as for EMOM
/// (`TimerKind.runningTap`).
struct HoldTimerView: View {
    @State private var timerModel: HoldTimerModel
    private let config: TimerConfig
    private let link: TimerScreenLink

    init(timerModel: HoldTimerModel, config: TimerConfig, link: TimerScreenLink = TimerScreenLink()) {
        self.timerModel = timerModel
        self.config = config
        self.link = link
    }

    /// The full duration before the start and after the end, the time remaining in between.
    private func shownTime(_ context: TimerScreenContext) -> TimeInterval {
        context.isCompleted || context.isWaitingToStart ? timerModel.totalDuration : timerModel.totalTimeRemaining
    }

    var body: some View {
        TimerScreen(
            model: timerModel,
            config: config,
            link: link,
            // The center shows the time remaining, so a total below would repeat it.
            total: nil,
            accessibilitySummary: "\(timerModel.totalTimeRemaining.formatted) remaining"
        ) { context in
            ProgressRing(
                size: context.sizes.primaryRing,
                lineWidth: context.sizes.primaryLineWidth,
                progress: context.isCompleted || context.isWaitingToStart ? 1.0 : timerModel.progress,
                color: TimerKind.hold.color
            )
        } center: { context in
            TimerCenterStack(
                label: "HOLD",
                value: shownTime(context).formatted,
                color: TimerKind.hold.color,
                accessibilityLabel: "\(shownTime(context).formatted) remaining",
                context: context
            )
        }
    }
}

// MARK: - Preview
#Preview("Hold Timer") {
    NavigationStack {
        KindTimerView(
            config: TimerConfig(kind: .hold, duration: 45, targetReps: nil, exerciseName: "Plank"),
            feedbackProvider: DefaultFeedback(),
            link: TimerScreenLink()
        )
    }
    .environment(AppSettings())
    .previewTimerSession()
}
