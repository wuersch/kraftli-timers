//
//  TimerKind.swift
//  Kraftli Timers
//
//  Timer type enumeration.
//

import Foundation
import HealthKit

/// `nonisolated` so the sync value types (`TimerConfig`, `TimerState`), which are decoded
/// off the main actor, can carry a kind.
nonisolated enum TimerKind: String, Codable, CaseIterable, Sendable {
    case emom  = "EMOM"
    case amrap = "AMRAP"
    case forTime = "For Time"
    /// A plain countdown for an exercise held for time, such as a plank: no reps and
    /// no rounds (UC-0017).
    case hold = "Hold"

    /// False for For Time, which counts up until declared done; the other kinds are
    /// time-boxed (ADR-0010).
    var hasFixedDuration: Bool {
        switch self {
        case .emom, .amrap, .hold: true
        case .forTime: false
        }
    }

    /// Whether a timer of this kind has a rep count: one rep per interval for EMOM, the
    /// target for For Time. AMRAP counts rounds instead, and a Hold counts nothing.
    var hasTargetReps: Bool {
        switch self {
        case .emom, .forTime: true
        case .amrap, .hold: false
        }
    }

    /// Maps timer kind to the most appropriate HealthKit activity type.
    /// All kinds are forms of high-intensity interval training.
    var healthKitActivityType: HKWorkoutActivityType {
        switch self {
        case .emom, .amrap, .forTime, .hold:
            return .highIntensityIntervalTraining
        }
    }
}
