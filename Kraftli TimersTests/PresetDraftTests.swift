//
//  PresetDraftTests.swift
//  Kraftli TimersTests
//
//  The editing rules shared by the iPhone and Watch preset editors.
//

import Foundation
import Testing
@testable import Kraftli_Timers

@MainActor
struct PresetDraftTests {

    @Test func newDraft_usesTheDefaults() {
        let draft = PresetDraft()

        #expect(draft.kind == .emom)
        #expect(draft.exerciseId == nil)
        #expect(draft.durationMinutes == 20)
        #expect(draft.targetReps == TimerPreset.defaultForTimeReps)
    }

    @Test func draftOfPreset_takesItsValues() {
        let exerciseId = UUID()
        let preset = TimerPreset(kind: .emom, durationInterval: 600, targetReps: 30, exerciseId: exerciseId)

        let draft = PresetDraft(preset: preset)

        #expect(draft == PresetDraft(kind: .emom, exerciseId: exerciseId, durationMinutes: 10, targetReps: 30))
    }

    /// A For Time preset stores no duration; switching its kind then needs one to offer.
    @Test func draftOfForTimePreset_offersTheDefaultDuration() {
        let preset = TimerPreset(kind: .forTime, durationInterval: 0, targetReps: 50)

        #expect(PresetDraft(preset: preset).durationMinutes == 20)
    }

    @Test func draftOfAMRAPPreset_offersTheDefaultReps() {
        let preset = TimerPreset(kind: .amrap, durationInterval: 300, targetReps: nil)

        #expect(PresetDraft(preset: preset).targetReps == TimerPreset.defaultForTimeReps)
    }

    @Test func repsRange_emom_isCappedByTheDuration() {
        let draft = PresetDraft(kind: .emom, durationMinutes: 1)

        #expect(draft.repsRange == 1...TimerPreset.maximumReps(forDuration: 60))
    }

    @Test func repsRange_forTime_isIndependentOfTheDuration() {
        let draft = PresetDraft(kind: .forTime, durationMinutes: 1)

        #expect(draft.repsRange == TimerPreset.forTimeRepsRange)
    }

    @Test func clampTargetReps_afterSwitchingFromForTimeToEMOM() {
        var draft = PresetDraft(kind: .forTime, durationMinutes: 1, targetReps: 999)

        draft.kind = .emom
        draft.clampTargetReps()

        #expect(draft.targetReps == TimerPreset.maximumReps(forDuration: 60))
    }

    @Test func intervalDuration_dividesTheDurationByTheReps() {
        let draft = PresetDraft(kind: .emom, durationMinutes: 10, targetReps: 20)

        #expect(draft.intervalDuration == 30)
    }

    // MARK: - Holds (UC-0006 extensions 3f–3h, UC-0007 extension 1b)

    private let plank = ExerciseInfo(name: "Plank", description: "", formTips: [], muscleGroup: .core, isHold: true)
    private let wallSit = ExerciseInfo(
        name: "Wall Sit", description: "", formTips: [], muscleGroup: .lowerBody, isHold: true
    )
    private let burpees = ExerciseInfo(
        name: "Burpees", description: "", formTips: [], muscleGroup: .fullBody, secondsPerRep: 4
    )
    private let squats = ExerciseInfo(
        name: "Squats", description: "", formTips: [], muscleGroup: .lowerBody, secondsPerRep: 2
    )
    /// Alphabetical, as the real library is.
    private var library: [ExerciseInfo] { [burpees, plank, squats, wallSit] }

    @Test func hold_combinesOnlyWithHolds() {
        #expect(PresetDraft.canCombine(.hold, with: plank))
        #expect(!PresetDraft.canCombine(.hold, with: squats))

        for kind in [TimerKind.emom, .amrap, .forTime] {
            #expect(!PresetDraft.canCombine(kind, with: plank))
            #expect(PresetDraft.canCombine(kind, with: squats))
        }
    }

    /// An exercise that is no longer in the library doesn't stop a timer from working.
    @Test func noExercise_combinesWithEveryKind() {
        for kind in TimerKind.allCases {
            #expect(PresetDraft.canCombine(kind, with: nil))
        }
    }

    @Test func holdDraft_listsOnlyHolds() {
        let draft = PresetDraft(kind: .hold, exerciseId: plank.id)

        #expect(draft.offers(plank))
        #expect(draft.offers(wallSit))
        #expect(!draft.offers(squats))
    }

    /// Holds stay listed under the other kinds: choosing one is the way to Hold.
    @Test func otherKinds_listEveryExercise() {
        for kind in [TimerKind.emom, .amrap, .forTime] {
            let draft = PresetDraft(kind: kind, exerciseId: squats.id)

            #expect(draft.offers(plank))
            #expect(draft.offers(burpees))
        }
    }

    @Test func choosingAHold_switchesTheKindToHold() {
        var draft = PresetDraft(kind: .forTime, exerciseId: squats.id)

        draft.chooseExercise(plank.id, in: library)

        #expect(draft.kind == .hold)
        #expect(draft.exerciseId == plank.id)
    }

    @Test func choosingARepExercise_keepsTheKind() {
        var draft = PresetDraft(kind: .amrap, exerciseId: squats.id)

        draft.chooseExercise(burpees.id, in: library)

        #expect(draft.kind == .amrap)
        #expect(draft.exerciseId == burpees.id)
    }

    /// The picker doesn't list rep exercises under Hold, but the rule holds anyway.
    @Test func choosingARepExercise_leavesHoldForEMOM() {
        var draft = PresetDraft(kind: .hold, exerciseId: plank.id)

        draft.chooseExercise(squats.id, in: library)

        #expect(draft.kind == .emom)
    }

    @Test func choosingHold_switchesToTheFirstHold() {
        var draft = PresetDraft(kind: .emom, exerciseId: squats.id)

        draft.chooseKind(.hold, in: library)

        #expect(draft.kind == .hold)
        #expect(draft.exerciseId == plank.id)
    }

    @Test func leavingHold_switchesToTheFirstRepExercise() {
        var draft = PresetDraft(kind: .hold, exerciseId: wallSit.id)

        draft.chooseKind(.amrap, in: library)

        #expect(draft.kind == .amrap)
        #expect(draft.exerciseId == burpees.id)
    }

    @Test func choosingAnotherRepKind_keepsTheExercise() {
        var draft = PresetDraft(kind: .emom, exerciseId: squats.id)

        draft.chooseKind(.forTime, in: library)

        #expect(draft.exerciseId == squats.id)
    }

    /// Switching to EMOM applies its cap on the reps (UC-0006 extension 3c).
    @Test func choosingEMOM_clampsTheReps() {
        var draft = PresetDraft(kind: .forTime, exerciseId: squats.id, durationMinutes: 1, targetReps: 999)

        draft.chooseKind(.emom, in: library)

        #expect(draft.targetReps == TimerPreset.maximumReps(forDuration: 60))
    }

    /// A timer saved before Hold existed stays as it is until its kind or exercise is
    /// chosen anew: it is shown, edited and stored unchanged.
    @Test func legacyPair_isUnchangedByEditingTheDuration() {
        let preset = TimerPreset(kind: .emom, durationInterval: 600, targetReps: 10, exerciseId: plank.id)
        var draft = PresetDraft(preset: preset)

        draft.durationMinutes = 5
        draft.clampTargetReps()

        #expect(draft.kind == .emom)
        #expect(draft.exerciseId == plank.id)
        #expect(draft.offers(plank))
        #expect(draft.storedDuration == 300)
        #expect(draft.storedReps == 10)
    }

    @Test func legacyPair_followsTheRuleOnceTheKindIsChosen() {
        var draft = PresetDraft(kind: .emom, exerciseId: plank.id)

        draft.chooseKind(.amrap, in: library)

        #expect(draft.exerciseId == burpees.id)
    }

    @Test func holdDraft_storesSecondsAndNoReps() {
        let draft = PresetDraft(kind: .hold, exerciseId: plank.id, durationMinutes: 20, targetReps: 100, holdSeconds: 45)

        #expect(draft.storedDuration == 45)
        #expect(draft.storedReps == nil)
    }

    @Test func draftOfHoldPreset_takesItsSeconds_andOffersTheDefaultsForOtherKinds() {
        let preset = TimerPreset(kind: .hold, durationInterval: 45, exerciseId: plank.id)

        let draft = PresetDraft(preset: preset)

        #expect(draft.holdSeconds == 45)
        #expect(draft.durationMinutes == PresetDraft.defaultDurationMinutes)
        #expect(draft.targetReps == TimerPreset.defaultForTimeReps)
    }

    /// The seconds and the minutes are kept apart, so a detour over Hold loses neither.
    @Test func switchingToHoldAndBack_keepsTheMinutesAndTheReps() {
        var draft = PresetDraft(kind: .emom, exerciseId: squats.id, durationMinutes: 10, targetReps: 30)

        draft.chooseKind(.hold, in: library)
        draft.chooseKind(.emom, in: library)

        #expect(draft.durationMinutes == 10)
        #expect(draft.targetReps == 30)
    }

    // MARK: - Session steps (UC-0013)

    @Test func stepOfDraft_storesWhatAPresetWouldStore() {
        let exerciseId = UUID()

        let forTime = PresetDraft(kind: .forTime, exerciseId: exerciseId, durationMinutes: 20, targetReps: 30).step()
        #expect(forTime.kind == .forTime)
        #expect(forTime.durationInterval == 0)
        #expect(forTime.targetReps == 30)
        #expect(forTime.exerciseId == exerciseId)

        let amrap = PresetDraft(kind: .amrap, durationMinutes: 4, targetReps: 100).step()
        #expect(amrap.durationInterval == 240)
        #expect(amrap.targetReps == nil)

        let hold = PresetDraft(kind: .hold, exerciseId: exerciseId, holdSeconds: 30).step()
        #expect(hold.kind == .hold)
        #expect(hold.durationInterval == 30)
        #expect(hold.targetReps == nil)
    }

    @Test func draftOfHoldStep_roundTrips() {
        let step = SessionStep(kind: .hold, exerciseId: UUID(), durationInterval: 45, targetReps: nil)

        #expect(PresetDraft(step: step).step(id: step.id) == step)
    }

    @Test func draftOfStep_roundTrips_andKeepsTheStepsIdentity() {
        let step = SessionStep(kind: .emom, exerciseId: UUID(), durationInterval: 300, targetReps: 50)

        #expect(PresetDraft(step: step).step(id: step.id) == step)
    }
}
