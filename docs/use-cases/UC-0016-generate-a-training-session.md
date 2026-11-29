# UC-0016: Generate a training session

- **Status:** approved
- **Primary Actor:** Athlete
- **Goal:** As an athlete, I want the app to propose a complete, named training session for a body
  focus, a length and a level, optionally steered by a description of my goals or constraints, so
  I get a fresh workout without composing it by hand.
- **Scope:** Kraftli Timers (iPhone app)
- **Level:** subfunction

## Preconditions

- The athlete is creating or changing a session ([UC-0013](UC-0013-compose-a-training-session.md)).
- The device's on-device language model is available. Where it isn't, generation isn't offered;
  there is no other way to generate a session.

## Success Guarantee

- The session being edited holds a generated proposal, a name and elements, in place of whatever
  it held before. The proposal isn't stored until the athlete saves the session
  ([UC-0013](UC-0013-compose-a-training-session.md) step 5).
- The proposal is a valid session under the rules of
  [UC-0013](UC-0013-compose-a-training-session.md) and may use every kind of element allowed there.
  In particular, a timer is a Hold exactly when its exercise is a hold
  ([UC-0006](UC-0006-manage-timer-presets.md)), so a hold gets a duration and no reps.
- Every exercise in the proposal comes from the exercise library
  ([UC-0007](UC-0007-choose-an-exercise.md)) and satisfies the athlete's choices:
  - **Focus:** for Upper body, Lower body and Core, every exercise belongs to that muscle group.
    For Full body, every exercise of the library is eligible.
  - **Level:** no exercise is harder than the chosen level. Beginner allows beginner exercises
    only, Intermediate adds intermediate ones, Advanced allows all.
  - **Equipment** isn't considered: a proposal may contain exercises that need a bar, such as
    Pull-ups. The athlete replaces what doesn't suit them.
- **Length:** the proposal's estimated length, as defined in
  [UC-0013](UC-0013-compose-a-training-session.md), is within 10% of the chosen length.
- **Name:** the proposal has a name of one to three words that no other session of the athlete has.
- The athlete's description is followed as far as the choices above allow. It can narrow or weight
  the proposal within them, never widen them, and the system doesn't verify that it was followed.
- Once the athlete keeps the proposal, it is an ordinary session: name and elements can be changed
  like those of any other session.

## Minimal Guarantee

- Until a valid proposal exists, the session being edited stays as it was. A proposal that breaks
  one of the rules above is never presented.
- Nothing is stored without the athlete saving the session.

## Trigger

While composing a session, the athlete asks to have it generated.

## Main Success Scenario

1. Athlete asks to have the session generated.
2. System asks for a focus (Upper body, Lower body, Core or Full body), a length (10, 20, 30 or
   40 minutes) and a level (Beginner, Intermediate or Advanced), and offers to take a description
   of goals or constraints in the athlete's own words.
3. Athlete makes the choices, optionally adds a description, and asks for a proposal.
4. System shows that it is working and generates a session together with a name.
5. System replaces the session being edited with the proposal and presents it with its estimated
   length.
6. Athlete keeps the proposal and continues composing
   ([UC-0013](UC-0013-compose-a-training-session.md) step 3) or saves it (step 5).

## Extensions

- 1a. The session being edited holds a name or elements that aren't an unchanged proposal:
  - 1a1. System says that generating replaces them and asks the athlete to confirm.
  - 1a2. Athlete confirms. Use case continues at step 2.
  - 1a3. Athlete declines. The session stays as it was. Use case ends.
- 3a. Athlete abandons generating:
  - 3a1. The session being edited stays as it was.
  - 3a2. Use case ends.
- 4a. Athlete cancels while the system is working:
  - 4a1. System stops. The session being edited stays as it was.
  - 4a2. Use case continues at step 2.
- 4b. The description conflicts with the choices, such as Lower body with "no leg work":
  - 4b1. The choices win. System follows the description only as far as it fits them.
  - 4b2. Use case continues at step 5.
- 4c. The generated name is already used by another session:
  - 4c1. System obtains a different name without involving the athlete.
  - 4c2. Use case continues at step 5.
- 4d. System can't produce a proposal that satisfies the guarantees:
  - 4d1. System says so. The session being edited stays as it was.
  - 4d2. Use case continues at step 2.
- 4e. The language model declines the request because of the description:
  - 4e1. System says that the description couldn't be used and suggests rewording or removing it.
  - 4e2. Use case continues at step 2.
- 4f. The description is in a language the language model doesn't support:
  - 4f1. System says so.
  - 4f2. Use case continues at step 2.
- 4g. The language model stops being available:
  - 4g1. System says that generating isn't possible right now. The session being edited stays as
    it was.
  - 4g2. Use case ends.
- 6a. Athlete asks for another proposal with the same choices and description:
  - 6a1. If the athlete has changed the proposal by hand, system asks for confirmation as in 1a.
  - 6a2. Use case continues at step 4. The new proposal replaces both the name and the elements;
    with few eligible exercises it may resemble the previous one.
- 6b. Athlete wants different choices or a different description:
  - 6b1. Use case continues at step 2.

## Special Requirements

- Generation runs entirely on the device. The choices, the description and the proposal don't
  leave it.
- Generating takes noticeably longer than other actions in the app; the athlete always sees that
  the system is working and can cancel.
- Without a description, the proposal is a balanced session for the chosen level.
- The name is meant to motivate: short, with some wit, not silly ("Little torture"). This is
  intent for the generation, not a rule the system checks.

## Related Information

- [UC-0013](UC-0013-compose-a-training-session.md) (composing, saving and abandoning the session;
  the estimated length), [UC-0015](UC-0015-run-a-training-session.md) (running it)
- Exercise library with muscle groups and difficulty:
  [ADR-0009](../adr/ADR-0009-bundled-exercise-library.md)
- Interaction design: [ui-spec.md](ui-spec.md#generate-session-sheet) and the generate row of the
  [session editor](ui-spec.md#session-editor-sheet).
- How the rules and the language model share the work:
  [ADR-0013](../adr/ADR-0013-language-model-plans-code-builds-generated-sessions.md)
- Deferred: choosing equipment, regenerating only the name or only the elements, intensity as a
  choice of its own. Programs over several weeks stay in the [backlog](../backlog.md).
