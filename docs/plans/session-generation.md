# Plan: Generate a training session (UC-0016 / ADR-0013)

**Branch**: `feature/generate-session`
**Status**: Not started. UC-0016, ADR-0013 and the ui-spec sections are approved; no code yet.
**Date**: 2026-11-29

Goal: while composing a session, the athlete chooses focus, length and level, optionally adds a
description, and gets a named proposal from the on-device language model. The model plans
(exercises, kinds, structure, relative sizes); pure code builds the numbers and checks every rule
before anything is shown.

## Where each requirement is realized

| Requirement | Realized by |
|---|---|
| Focus and level (UC-0016 guarantees) | Step 1: eligibility filter; Step 5: the schema offers only eligible exercises; Step 3: check |
| Length within 10% | Step 2: builder; Step 3: check |
| Valid session, Hold pairing rule | Step 2: builder; Step 3: check |
| Name of 1–3 words, not taken (4c) | Step 3: name choice |
| No valid proposal (4d) | Step 3: check; Step 4: generator |
| Description declined / unsupported language (4e, 4f) | Step 5: error mapping |
| Model not available (precondition, 4g) | Step 5: availability; Step 6: row absent |
| Working indicator, cancel (4a) | Step 6: task cancellation |
| Replace confirmation, Generate Again (1a, 6a, 6b) | Step 6: proposal tracking in the editor |
| Stays on the device | Step 5: `SystemLanguageModel` only |

## Facts this plan rests on

Checked on 2026-11-29 against the code on this branch and the iOS 27.2 SDK's `FoundationModels`
interface file.

- **Library**: 22 exercises. Eligible exercises are scarce in places: Upper body + Beginner has
  exactly one, Core + Beginner three (one of them the Plank). Two holds exist (Plank, Wall Sit);
  they are the only exercises without a pace.
- **Limits a step must respect** (UC-0006, UC-0013): EMOM and AMRAP last whole minutes, 1–60;
  EMOM reps at most one per 3 s; For Time 1–999 reps and no duration; Hold 10 s–10 min in 5 s
  steps and no reps; a loop has 2–20 rounds and a rest of 0–600 whole seconds.
- **Estimated length**: `SessionEstimate` already computes it, including `pace × reps^1.1` for
  For Time. The builder and the check use it, so there is one definition of "length".
- **Session names**: `SessionNaming.isTaken` compares trimmed and case-insensitively.
- **Framework**:
  - `SystemLanguageModel` and `LanguageModelSession` exist from iOS 26.0, so the deployment
    target (26.2) can stay. They are unavailable on watchOS: everything that imports the
    framework stays out of the Watch target.
  - Run-time schemas: `DynamicGenerationSchema(name:properties:)`, `…(name:anyOf: [String])`,
    `…(arrayOf:minimumElements:maximumElements:)`, then `GenerationSchema(root:dependencies:)`,
    which throws. `session.respond(to:schema:options:)` returns `GeneratedContent`.
  - Sampling: `GenerationOptions.SamplingMode.random(top:seed:)`.
  - Availability: `SystemLanguageModel.default.availability` with the reasons
    `deviceNotEligible`, `appleIntelligenceNotEnabled`, `modelNotReady`. The model is observable.
  - **Two error families.** `LanguageModelSession.GenerationError` (`guardrailViolation`,
    `refusal`, `unsupportedLanguageOrLocale`, …) is deprecated from iOS 27 in favour of
    `LanguageModelError`, which exists only from iOS 27. Which one iOS 27 actually throws is not
    known from the interface; the mapping must handle both.

## Steps

Each step builds on its own and comes with unit tests (Swift Testing). Steps 1–4 need no language
model and no UI. New files go to `Kraftli Timers/Features/Training/Generation/` unless noted.
Targeted suites only, run sequentially with `-parallel-testing-enabled NO`; the full suite needs
the user's OK (CLAUDE.md).

### 0. Probe the model on a device (throwaway)

The riskiest assumption is that the on-device model fills the plan schema sensibly. Check it
before building around it.

- A scratch view or a test-only entry point, not merged: build the schema of step 5 for one
  combination, send three or four prompts with and without a description, print the raw content.
- Find out:
  - whether the simulator offers the model at all on this Mac, or whether a device is required;
  - how long a response takes, and whether five names add noticeably;
  - whether the flat block shape (below) is filled reliably, compared with `anyOf` of two shapes;
  - which error type a refused description and a German description produce on iOS 27.
- Outcome: confirm or correct the plan shape and the error mapping before step 1. Nothing from
  this step is committed.

### 1. Choices, eligibility and the plan (pure Swift)

- `GenerationChoices`: `focus` (`MuscleGroup`, where `.fullBody` means every exercise),
  `lengthMinutes` (10, 20, 30, 40), `level` (`Difficulty`), `description` (String). Defaults Full,
  20, Intermediate. `Codable`, for remembering the last choices.
- `GenerationChoices.eligibleExercises(in:)`: the filter. Level is an upper bound, so `Difficulty`
  gets an order (`Comparable`). An exercise without a difficulty counts as beginner.
- `SessionPlan`: what the planner returns. Plain value types, no framework import.
  - `names: [String]`
  - `blocks: [Block]`, each with `size` (small, medium, large), `rounds` (1 = no loop) and
    `timers: [PlannedTimer]` (`exerciseID`, `kind`).
  - **Flat block instead of "timer or loop"**: one shape is easier for a small model than a
    choice between two. A block with one round and one timer is a single step.
  - **Sizes instead of numbers**: the "relative share" of ADR-0013 as three words, weighted
    1 : 2 : 3 by the builder. The model never writes a number that must add up.
  - `kind` offers EMOM, AMRAP and For Time only. Hold is never chosen; the builder derives it.
- Tests: the filter for all twelve focus × level combinations against a small fixture library
  and against the bundled one (none is empty); level as an upper bound; Full takes every group.

### 2. The builder (pure Swift)

`SessionBuilder.build(_ plan:, choices:, library:, pace:) -> [SessionElement]`. This is the part
ADR-0013 calls "ours to design"; the rules below are a first version to tune after step 0.

- **Normalise the plan**: drop timers whose exercise isn't eligible (can't happen through the
  schema, but the builder doesn't trust its input), drop empty blocks, cap the blocks and the
  timers per block (the same caps as the schema, step 5).
- **Kinds**: a hold becomes Hold whatever the plan says; a rep-counted exercise keeps its kind.
- **Time per block**: the chosen length in seconds, split by the size weights.
- **A single step** gets its block's time:
  - EMOM, AMRAP: rounded to whole minutes, at least 1.
  - Hold: rounded to 5 s, kept within 10 s–10 min.
  - For Time: reps from inverting the estimate, `reps = (seconds / pace)^(1/1.1)`, kept within
    1–999.
- **A loop** splits its block's time over the rounds:
  - rest between rounds by level: Beginner 30 s, Intermediate 20 s, Advanced 10 s;
  - the time left per round is split evenly among its timers;
  - if a timer would get less than its minimum (1 min for EMOM and AMRAP, 10 s for a Hold), the
    rounds are reduced; below 2 rounds the loop is dissolved into single steps.
- **EMOM reps**: one rep per interval of `pace × factor`, with the factor by level (Beginner 3,
  Intermediate 2.5, Advanced 2), so there is rest in every interval. Kept within the 3 s minimum.
- **Closing the gap**: rounding moves the total. The builder then measures it with
  `SessionEstimate` and corrects the remainder in the finest unit available, in this order: a
  loop's rest (5 s), a Hold (5 s), For Time reps, and last a minute on the longest EMOM or AMRAP.
  It stops once the estimate is within 3% or nothing can move.
- Step and loop ids are fresh `UUID`s on every build.
- Tests:
  - every kind as a single step lands on its block's time within its granularity;
  - a hold planned as EMOM, AMRAP or For Time comes out as Hold without reps;
  - a loop keeps its rounds when they fit, loses rounds when they don't, dissolves below 2;
  - EMOM reps respect the 3 s minimum; For Time reps round-trip through `SessionEstimate`;
  - an exercise unknown to the library is dropped;
  - **the matrix**: for every focus × length × level, a few hundred plans from a seeded random
    plan generator (single block, maximum blocks, maximum rounds, only For Time, only holds)
    build to a session that passes the check of step 3 — or, for plans that can't reach the
    length (only holds in a 40-minute session), fail it rather than return something wrong.

### 3. The check and the name (pure Swift)

- `ProposalCheck.issues(of elements:, name:, choices:, library:, otherNames:)`: every rule of
  UC-0016 again, independent of how the builder works.
  - not empty, no empty loop, rounds and rest within range (`SessionLoop`);
  - every step within the limits of its kind, and Hold exactly for holds;
  - every exercise in the library, of the focus, not above the level;
  - `SessionEstimate` within 10% of the chosen length;
  - the name has one to three words and isn't taken.
- `ProposalName.choose(from candidates:, otherNames:) -> String?`: the first candidate that,
  trimmed, has one to three words and isn't taken (`SessionNaming.isTaken`).
- Tests: one failing case per rule; name choice with taken names, four-word names, empty and
  whitespace-only candidates, and no usable candidate.

### 4. Planner seam and generator

- `Services/SessionPlanner.swift`:
  - `protocol SessionPlanner { var isAvailable: Bool { get }; func plan(for:, eligible:, avoiding:) async throws -> SessionPlan }`
  - `SessionPlannerError`: `descriptionDeclined`, `unsupportedLanguage`, `unavailable`,
    `failed`. The views know these four only, never a framework error.
  - `SilentSessionPlanner`: returns a fixed plan, or throws a given error, after an optional
    delay. For previews, tests, and the simulator if step 0 shows the model isn't there.
- `SessionGenerator.generate(choices:, otherNames:, previous:) async throws -> SessionDraft`:
  filter → plan → build → check → name. The one place where the parts meet.
  - **Asking again**: a plan that builds to an invalid proposal, or without a usable name, is
    requested once more; after the second miss the result is "no valid proposal" (4d). Two
    requests are the most the athlete waits for.
  - **A different proposal on Generate Again**: the exercises of the previous proposal are
    passed as `avoiding` and mentioned in the prompt as a wish, not a rule. With one eligible
    exercise the proposal can only repeat it, which UC-0016 6a2 allows.
  - Cancellation: `Task.checkCancellation()` between the stages; a cancelled run returns nothing.
- Tests with `SilentSessionPlanner`: success; an invalid first plan and a valid second; two
  invalid plans; no usable name; each planner error passed through; cancellation leaves no
  result.

### 5. The Foundation Models planner (iPhone only)

`Services/DefaultSessionPlanner.swift`, the only file that imports `FoundationModels`. It never
joins the Watch target.

- **Availability**: `isAvailable` reads `SystemLanguageModel.default.availability`. All three
  unavailable reasons mean the same to the athlete: the row is absent.
- **Schema**, built per request:
  - `exercise`: `anyOf` the eligible exercises' names. Names map back to ids in the planner.
  - `kind`: `anyOf` EMOM, AMRAP, For Time. `size`: `anyOf` small, medium, large.
  - `rounds`: an integer guided to 1–5.
  - `blocks`: array with at least 1 and at most 3, 4, 5 or 6 elements for 10, 20, 30 or 40
    minutes; `timers`: 1–3 per block. The caps keep every timer at a sensible length.
  - `names`: array of exactly five strings.
- **Instructions** (fixed): what a session is, what the kinds mean, that holds are held for
  time, that sizes are relative, that names are one to three words with some wit, and that the
  athlete's description may narrow but never widen the choices.
- **Prompt** (per request): focus, length, level, the eligible exercises with their group, level
  and a hold mark, the exercises to avoid if any, and the description as the athlete wrote it.
- **A fresh `LanguageModelSession` per request**, so no proposal influences the next one through
  the transcript. Default sampling (random); no seed.
- **Error mapping** to `SessionPlannerError`, one function, both families:
  - guardrail violation, refusal → `descriptionDeclined`;
  - unsupported language or locale → `unsupportedLanguage`;
  - assets unavailable, or `availability` no longer `.available` → `unavailable`;
  - everything else, including a schema that fails to build and content that can't be read
    → `failed`.
  - `LanguageModelError` is matched inside `if #available(iOS 27, *)`.
- No unit tests: the test host has no model. Checked by hand (see the device checklist).

### 6. The editor and the sheet

- **Editor state** (`SessionEditorView`):
  - `proposal: SessionDraft?`, the last proposal as it was generated. "Unchanged proposal"
    means `draft == proposal`; an empty draft needs no confirmation either. This rule goes into
    `SessionDraft` as a function, so it is tested without a view.
  - `lastChoices: GenerationChoices?` for Generate Again; `generation: Task<Void, Never>?` while
    one runs; `generationFailure: SessionPlannerError?` for the line under the row.
- **The row** below the add buttons, absent while the planner isn't available:
  - "Generate Session…" opens the sheet; with a proposal it reads "Generate Again" and has a
    "…" that reopens the sheet with the choices filled in.
  - While generating again: blocks dimmed, spinner and "Generating…", a tap cancels.
  - The "Replace this session?" alert before generating over anything that isn't an unchanged
    proposal.
- **`GenerateSessionSheet`**: three segmented pickers, the text field with its footer, the
  Generate capsule, the failure line above it with the four texts of the ui-spec. It reports a
  finished proposal to the editor through a closure and closes; Cancel while generating stops
  the task and keeps the sheet open.
- **Last choices**: focus, length and level are remembered in `AppSettings` (UserDefaults). The
  description is not remembered across sheets of different sessions; it lives with
  `lastChoices` for as long as the editor is open.
- **Applying a proposal**: `draft = proposal` inside `withAnimation`; `issues` is cleared.
- **Planner injection**: an environment value holding `any SessionPlanner`, `DefaultSessionPlanner`
  in the app, `SilentSessionPlanner` in previews.
- Tests: the "unchanged proposal" rule in `SessionDraftTests`. The views are checked in the
  simulator with the silent planner and on a device with the real one.

### 7. Close out

- UC-0016 and ADR-0013 to `implemented`; `docs/scope.md`; a "Session generation" section in
  `docs/architecture.md` (the pipeline and the seam); the backlog entry keeps only programs.
- Correct the ui-spec where the build deviated, and ADR-0013 if step 0 changed the plan shape.
- `git diff` on `project.pbxproj`: no membership exception is expected, since nothing here is
  shared with the Watch.
- Version 2.0.0 and the release happen on the user's word, not as part of this plan.

## Device checklist (iPhone with Apple Intelligence)

1. With Apple Intelligence off, the row is absent; switched on, it appears without a restart.
2. Every focus × level at 20 minutes produces a proposal; lengths 10 and 40 for Full.
3. Upper body + Beginner (one eligible exercise) still produces a valid session.
4. A description steers the result ("no jumping", "mostly core holds").
5. A description that contradicts the choices doesn't break them (Lower body, "no leg work").
6. A German description, and one the model refuses, show their own messages.
7. Cancel in the sheet and in the editor leaves the session as it was.
8. Generate Again gives a different session and name; after an edit it asks before replacing.
9. Saving a proposal, then running it, including one with a Hold in a loop.
10. Timing: how long a proposal takes on the device, noted here.

## Decisions to confirm

| # | Question | Proposed |
|---|---|---|
| 1 | Plan shape | **Agreed 2026-11-29:** flat block (rounds 1 = no loop) with sizes small / medium / large, as the shape step 0 starts with. One round with several timers means those timers in a row, without a loop |
| 2 | Deployment target | **Agreed 2026-11-29:** stay on iOS 26.2 and map both error families, rather than raise it to 27 |
| 3 | Requests per generation | At most two (one repeat after an unusable plan) |
| 4 | Rest between loop rounds | 30 / 20 / 10 s by level |
| 5 | EMOM density | One rep per 3 / 2.5 / 2 × the exercise's pace, by level |
| 6 | Remembered between sheets | Focus, length and level; not the description |
| 7 | Simulator without the model | Silent planner behind a debug launch argument, so the UI can be built there |

## Risks

- **The model fills the schema poorly** (repeats one exercise, ignores the description, dull
  names). Step 0 exists to find this out first; the levers are the instructions, the plan shape
  and the caps, none of which touch the builder's tests.
- **Thin library**: with one to three eligible exercises a session is repetitive however good
  the plan. This is a content matter (more exercises), not something generation can fix.
- **Builder rules shape every session.** Rests and EMOM density are guesses until sessions have
  been run. They are constants in one file.
- **The model changes with an iOS update.** The check keeps a worse model from producing an
  invalid session; it can't keep it from producing a boring one.
- **Error behaviour on iOS 27** is read from the interface, not observed. Step 0 observes it.

## New concepts for this project

Worth an explanation when they first appear in code (CLAUDE.md, learning project):

- Guided generation with a schema built at run time, and reading `GeneratedContent` by property.
- A cancellable `Task` held in `@State`, and `Task.checkCancellation()` in a pipeline.
- Observing a framework object (`SystemLanguageModel`) for availability.
- `if #available` for an API that replaces a deprecated one.
- An environment value for a service behind a protocol.
