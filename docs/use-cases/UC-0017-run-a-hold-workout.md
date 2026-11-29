# UC-0017: Run a Hold workout

- **Status:** implemented
- **Primary Actor:** Athlete
- **Goal:** As an athlete, I want to hold a position such as a plank for a set time and have the
  time counted down, so I can concentrate on the hold instead of watching a clock.
- **Scope:** Kraftli Timers (iPhone app)
- **Level:** user-goal

## Preconditions

- A Hold preset exists: a hold (an exercise held for time, such as a plank) and a duration of
  10 seconds to 10 minutes ([UC-0006](UC-0006-manage-timer-presets.md)), or the Hold is a step of a
  session ([UC-0015](UC-0015-run-a-training-session.md)). It has no rep count.

## Success Guarantee

- The workout ran to the end of its duration.
- The completed workout is recorded with its duration and neither reps nor rounds
  ([UC-0005](UC-0005-record-a-workout.md)).
- The athlete has seen a summary of the workout.

## Minimal Guarantee

- A workout ended early is recorded as stopped early once it had at least 1 minute of active time,
  otherwise not at all ([UC-0005](UC-0005-record-a-workout.md)).

## Trigger

The athlete starts a Hold preset.

## Main Success Scenario

1. Athlete starts a Hold preset.
2. System determines which device runs the workout
   ([UC-0003](UC-0003-run-an-iphone-started-workout-with-the-watch.md)). Without a paired Watch app,
   the iPhone runs it.
3. System counts down 3 seconds ("3, 2, 1, GO"), with an audible beep for each count.
4. System starts the workout.
5. System continuously shows the time remaining, its progress and the exercise. It gives no
   signals during the workout; there is nothing to count and no interval to pace.
6. Athlete holds the position until the duration has elapsed, without reporting anything to System.
7. When the duration has elapsed, System marks the workout as done and plays the completion sound.
   If confetti is enabled, System also shows it.
8. System records the completed workout with its duration ([UC-0005](UC-0005-record-a-workout.md)).
9. System shows the workout summary: kind and duration, plus active calories and average/maximum
   heart rate when a Watch tracked the workout.
10. Athlete closes the summary and returns to the presets.

## Extensions

- 3a. Athlete tries to pause or stop during the countdown:
  - 3a1. System ignores it.
  - 3a2. Use case continues at step 4.
- 5a. Athlete pauses the workout:
  - 5a1. System freezes the time and indicates that the workout is paused.
  - 5a2. Athlete resumes the workout.
  - 5a3. System continues from the frozen time. Pause time doesn't count toward the duration.
  - 5a4. Use case continues at step 5.
- 5b. Athlete ends the workout before the duration has elapsed:
  - 5b1. System stops the workout, records it as stopped early with its active time
    ([UC-0005](UC-0005-record-a-workout.md) extensions 1a–1b), and returns to the presets.
  - 5b2. Use case ends.
- 5c. The iPhone app moves to the background while the iPhone runs the workout:
  - 5c1. System pauses the workout. When the app returns to the foreground, it is still paused
    until Athlete resumes it, as in 5a2–5a3.
  - 5c2. Use case continues at step 5.
- 5d. The iPhone app moves to the background while a Watch owns the workout:
  - 5d1. The workout keeps running on the Watch. When the app returns, System shows the current
    time again.
  - 5d2. Use case continues at step 5.
- 7a. Sound is switched off ([UC-0010](UC-0010-configure-app-preferences.md)):
  - 7a1. System gives no audible signals: no countdown beeps and no completion sound.
  - 7a2. Use case continues at step 8.
- 8a. The duration is under 1 minute:
  - 8a1. The workout is recorded like any other completed workout; the 1-minute minimum applies
    only to workouts stopped early. A hold of under 1 minute that is stopped early is therefore
    never recorded.
  - 8a2. Use case continues at step 9.
- 9a. Watch data is pending, missing, or available: as in [UC-0001](UC-0001-run-an-emom-workout.md)
  extensions 10a–10c.
  - 9a1. Use case continues at step 10.

## Special Requirements

- Same as [UC-0001](UC-0001-run-an-emom-workout.md): the display stays awake while running, and
  audio mixes with other audio.
- The duration is recorded to the second, as for a For Time finish time
  ([UC-0012](UC-0012-run-a-for-time-workout.md)), so short holds still count toward the totals.

## Related Information

- Interaction design: [ui-spec.md](ui-spec.md#hold-timer)
- [UC-0002](UC-0002-run-an-amrap-workout.md) (the same countdown, with rounds counted),
  [UC-0003](UC-0003-run-an-iphone-started-workout-with-the-watch.md),
  [UC-0004](UC-0004-run-a-workout-on-apple-watch.md)
- Several sets of a hold are a loop in a session
  ([UC-0013](UC-0013-compose-a-training-session.md)), with the rest between the rounds.
- The number UC-0016 is taken by "Generate a training session", specified on another branch.
