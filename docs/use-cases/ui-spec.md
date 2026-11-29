# UI Specification

The interaction design that realizes the use cases. The use cases say *what* happens; this
document records *how* it looks and is operated today (v1.6.x). Where the two disagree, the use
case wins.

## Design Principles

- Native SwiftUI components throughout (List, NavigationStack, Form, pickers)
- Dark background, minimal UI; no glass effects
- Timer screens adapt to system light/dark mode
- Pill-shaped badges, monospaced digits for times, progress rings with smooth animations
- Accessibility labels on interactive elements
- Apple Health-inspired stats cards

## iPhone

### Tab Structure

| Tab | Purpose | Use cases |
|-----|---------|-----------|
| Timers | Preset list and launching | UC-0001, UC-0002, UC-0006, UC-0012 |
| Training | Week plan and sessions | UC-0013, UC-0014 |
| Stats | Stats dashboard and history | UC-0008, UC-0009 |
| Settings | Preferences, data, about | UC-0010, UC-0011 |

### Launch Screen

- Black background, two white arcs spinning in opposite directions around the app's push-up icon,
  "Kraftli Timers" fading in. Lasts 3 s and can't be skipped. Toggle: Settings → Launch Animation.

### Timer Preset List

- NavigationStack titled "Timers"; native List sorted by the athlete's order.
- Row: primary "EMOM · 20 min" / "AMRAP · 20 min" / "For Time" / "Hold · 45 sec"; secondary
  "Exercise · N Reps" (EMOM, For Time) or "Exercise" (AMRAP, Hold); blue play button on the trailing edge starts the workout.
- Toolbar: Edit (leading, only when presets exist), Add "+" (trailing).
- Swipe to delete (no confirmation). Edit mode: drag handles to reorder; tapping a row opens the
  editor; the play button is hidden.
- Empty state: "No Timers" — "Tap + to create your first timer".

### Preset Editor (Sheet)

- Segmented picker EMOM / AMRAP / For Time / Hold with a short description of the kind.
- Exercise row → [Exercise Selection](#exercise-selection) ("Select Exercise" if none).
- Wheel pickers: Duration (1–60 min; not for For Time); Total Reps (EMOM: 1 … 20 per minute;
  For Time: 1–999, default 100). Hold has one wheel only: Duration from 0:10 to 10:00 in steps of
  5 s, default 1:00.
- Interval text (EMOM): "N sec per interval" / "N min M sec per interval".
- Toolbar: Cancel (xmark) / Save (checkmark).
- Kind and exercise follow each other, so no kind is ever unavailable: choosing a hold (Plank,
  Wall Sit) selects Hold; selecting Hold switches the exercise to the first hold; selecting
  another kind while the kind is Hold switches to the first exercise counted in reps. Hold's
  description says that it is for exercises held for time.

### Exercise Selection

- While the kind is Hold, only holds are listed. Under every other kind all exercises are listed;
  choosing a hold there switches the kind to Hold.

- Alphabetical list of exercise cards; tapping a collapsed card selects it and returns.
- Info button expands one card at a time: description, muscle-group tag, difficulty pill, "Select".
- Filter button (filled while a filter is active) opens a half-height sheet: Muscle Group (All + 4),
  Difficulty (All + 3), "Reset" (disabled without filters), "Done". Filters combine with AND.
- Empty: "No Exercises Found" — "No exercises match your current filters." + "Clear Filters";
  without filters: "No exercises available."

### EMOM Timer

- Full screen, opens and starts the countdown immediately. Title "Exercise · EMOM".
- Drag handle (capsule); swipe down to close (ends the workout).
- Dual progress rings: outer = overall progress (white/gray); inner = interval (blue, orange in the
  last 3 s).
- Center: "INTERVAL" + large MM:SS — or "REPS current/total" with *Show Reps in Center*.
- Below: "TOTAL" + total time remaining.
- Countdown "3-2-1-GO" with a beep per count and a pulsing "Get ready".
- Tap anywhere to pause/resume; hint "Tap to pause" / "Tap to resume", hidden 5 s after start.
- Confetti for 3 s on completion (if enabled), then the [Workout Summary](#workout-summary).

### AMRAP Timer

- Like EMOM, title "Exercise · AMRAP", single indigo ring, large round counter with "ROUNDS".
- Tap to count a round (light haptic); tap while paused resumes; long-press (0.8 s) pauses/resumes
  (medium/light haptic). Hint "Tap to count · Hold to pause".

### For Time Timer

- Like AMRAP, title "Exercise · For Time", teal. A comet (solid round head, fading tail) circles
  the ring continuously, one lap per 10 s like a stopwatch hand; it freezes while paused
  and closes into a full ring when done.
- Center: "REPS" + large target rep count.
- Below: "ELAPSED" + elapsed time counting up; after done, "FINISH TIME".
- No signals during the workout.
- Tap = done (no confirmation; ignored during the countdown); tap while paused resumes; long-press
  (0.8 s) pauses/resumes. Hint "Tap when done · Hold to pause" / "Tap to resume".

### Hold Timer

- Like AMRAP, title "Exercise · Hold", single pink ring that empties with the time.
- Center: "HOLD" + the time remaining in large type. No counter.
- No TOTAL below the ring, since it would repeat the center. Its space stays, with "Get ready"
  during the countdown and the Watch-slash icon alone while changes are unconfirmed.
- No signals during the workout.
- Tap pauses, tap while paused resumes, as for EMOM. Hint "Tap to pause" / "Tap to resume".

### Watch Sync Indicators

- "Starting on Watch…" with a pulsing Watch icon until the Watch confirms (swipe-down still closes).
- Short notices in the hint line (2.5 s): "Watch not available — running on iPhone",
  "Synced with Watch".
- Watch-slash icon next to TOTAL while changes haven't been confirmed by the Watch.

### Workout Summary

- Replaces the timer 0.3 s after completion: header with kind and reps/rounds (Hold: the kind only); cards for Duration
  (For Time: "Finish Time" M:SS and pace "N.N s/rep"), Active Calories, Avg Heart Rate, Max Heart Rate ("--" while Watch data is pending).
- Without a Watch: footer "Connect Apple Watch for heart rate and calories".
- "Open Health" button when Health data exists. Swipe down to close.

### Training

- NavigationStack titled "Training", second tab. Toolbar: Add "+" (trailing) opens the
  [Session Editor](#session-editor-sheet) for a new session.
- **Session shape:** wherever a session appears, it is drawn as a bar of segments, one per timer
  in running order (loops unrolled), coloured by kind (EMOM blue, AMRAP indigo, For Time teal, Hold pink,
  rest gray) and sized by duration; For Time uses its estimate. Segments are separated by a small
  gap, which is dropped when a session has more segments than fit with it.
- **Week strip:** seven day tiles side by side, starting with the region's first weekday, labelled
  "Mon" … "Sun". A training day's tile shows its session's shape as a vertical stack; a rest day
  is an empty dashed outline. Today's label is a white pill. Tapping a tile selects the day
  (white ring); today is selected when the tab opens.
- **Selected day, with a session:** card with "TODAY · TUESDAY" (or just the weekday), the session
  name, "≈ N min · N timers", the shape as a bar with a bracket under each loop, and the timers as
  rows: kind colour, exercise, "5 min · 50 reps" / "4 min" / "30 reps · ≈ 4 min"; a loop's rows sit
  next to "N×" and end with "Rest · 1 min". "Change" opens a sheet with the session cards,
  the current one checked, and "Rest day". Swipe left on the card: "Remove" (gray, no
  confirmation) makes the day a rest day; the session itself stays. At the foot of the card,
  "Start" (play glyph, tinted capsule) opens the [Session Runner](#session-runner).
- **Selected day, rest:** "Rest day" — "Tap + on a session to train on Wednesdays." While a rest
  day is selected, each session card below carries a "+" that plans it on that day.
- **Sessions:** below the selected day, one card per session in alphabetical order: name, shape,
  "≈ N min", followed by the days it is planned on ("≈ 37 min · Mon, Thu"). Tap opens the [Session Editor](#session-editor-sheet). A blue play
  button on the trailing edge, as on a timer preset, starts the session in the
  [Session Runner](#session-runner); while a rest day is selected, the "+" sits to its left. Swipe to delete, with a
  confirmation alert: "Delete "Name"?" — "It is also removed from your week. This action cannot be
  undone." Long-press menu: Duplicate (opens the editor on a copy named "Name 2", "Name 3" …), Delete.
- Empty state (no sessions; the week strip is hidden): "No Sessions" — "Compose a session first,
  then plan it on your training days." + "New Session".

### Session Editor (Sheet)

- Toolbar: Cancel (xmark) / Save (checkmark); Save is always enabled.
- Name as a large title field (placeholder "Session Name"), below it "≈ N min · N timers" and the
  session shape, both updating with every change.
- **Blocks:** stacked without gaps, like a structogram, in running order.
  - Timer block, tinted by kind: kind in small caps, exercise name; trailing "5 min" + "50 reps"
    (EMOM), "4 min" (AMRAP), "30 reps" + "≈ 4 min" (For Time). Tap opens the
    [Step Editor](#step-editor-sheet).
  - Loop block: a rail on the leading edge with a repeat icon and "3×" that spans the loop's
    timer blocks, "+ Timer in loop", and a row "Rest between rounds" with "None" or the time.
    Tapping the rail or the rest row opens a "Loop" sheet: wheel for the rounds (2–20), wheels
    for the rest (0–10 min, seconds in steps of 5, at most 10 min).
  - Hold and drag moves a block. While it is dragged, a line in the accent colour marks the gap
    it would land in: before a block when held over its upper half, after it over the lower
    half. No line means the drop would change nothing. A timer can land in any gap: between
    session blocks (also between two loops, or above or below a loop via its rail or rest row),
    or between a loop's timers, which moves it into that loop. Over "+ Timer in loop" it becomes
    that loop's last timer, which is also the way into an empty loop. A loop never goes into a
    loop: held inside one, it lands before or after that loop.
  - "…" button on the trailing edge of each timer block and at the foot of each loop's rail,
    opening a menu: Move Up, Move Down (both within the block's level); for a session timer
    directly below or above a loop "Move into Loop Above" (as its last timer) / "Move into Loop
    Below" (as its first); for a loop's timer "Move out of Loop" (the first timer lands above
    the loop, any other below it); Delete (no confirmation). There is no long-press menu,
    because it would take the long press from the drag.
- Below the blocks: "+ Timer" (opens the Step Editor), "+ Preset" (sheet "Add from Preset" listing
  the timer presets; tapping one adds a copy; without presets: "No Timers" — "Create timer presets
  on the Timers tab"), "+ Loop" (adds an empty 2× loop).
- Below these, set apart because it replaces the whole session instead of adding a block:
  "Generate Session…" (sparkles glyph), which opens the [Generate Session](#generate-session-sheet)
  sheet. The row is absent while the on-device language model isn't available; there is no
  disabled state and no explanation.
  - Once the editor shows a proposal, the row reads "Generate Again": one tap generates anew with
    the same choices and description. A "…" on its trailing edge reopens the sheet with them
    filled in.
  - While generating again, the blocks are dimmed and the row shows a spinner and "Generating…";
    tapping it cancels and leaves the session as it was.
  - If the name or the blocks aren't an unchanged proposal, generating asks first: alert "Replace
    this session?" — "Name and timers are replaced by the generated session." — Replace / Cancel.
  - A failure while generating again shows under the row, with the texts of the sheet.
- A failed save keeps the sheet open and marks each problem in place: under the name "Give the
  session a name." or "Another session already has this name." (names compare trimmed and without
  regard to case); below the blocks "Add at least one timer."; inside an empty loop "This loop
  needs at least one timer."

### Step Editor (Sheet)

- The [Preset Editor](#preset-editor-sheet) form (kind, exercise, wheels) applied to one timer of
  a session. Titles "New Timer" / "Edit Timer"; Cancel (xmark) / Done (checkmark) returns to the
  Session Editor, where Save stores everything.

### Generate Session (Sheet)

- Opened from the Session Editor ([UC-0016](UC-0016-generate-a-training-session.md)). Title
  "Generate Session"; Cancel (xmark).
- Three segmented pickers: "Focus" (Upper / Lower / Core / Full), "Length" (10 / 20 / 30 / 40 min),
  "Level" (Beginner / Intermediate / Advanced). The sheet opens with the choices of the last
  generation; the first time with Full, 20 min, Intermediate.
- Text field "Goals or constraints (optional)", several lines. Footer: "Focus, length and level
  always apply. Choose Full to mix."
- "Generate" (sparkles glyph, tinted capsule). While the model works it shows a spinner and
  "Generating…", the pickers and the field are disabled, and Cancel stops generating and keeps
  the sheet open.
- On success the sheet closes and the editor shows the proposal: name, "≈ N min · N timers",
  shape and blocks.
- Failures show above the button and keep the sheet open:
  - no valid proposal: "Couldn't generate a session. Try again or change your choices."
  - description declined: "This description couldn't be used. Reword or remove it."
  - description in an unsupported language: "This language isn't supported."
  - model no longer available: "Generating isn't possible right now." The button is disabled.

### Session Runner

- Full screen, opened by "Start" or a session's play button. It runs the session as it was at
  that moment. It closes only through "End Session" or the summary's "Done".
- **Title**, on every screen but the summary: in the navigation bar, as for a single timer.
  Between timers and during a rest it is the session's name; while a timer runs it is
  "Push-ups · AMRAP". Where swiping down does something (a running timer, a rest), the drag
  handle is below the title, as on a single timer.
- **Progress bar**, on every screen but the summary: the session's shape as a thin bar (4 pt
  high, narrower than the buttons), one segment per timer and rest, coloured by kind and as long
  as its duration. The segments already behind are dimmed. It sits just under the screen's
  centre: under the total time of a running timer, under the lines between timers and during
  a rest. No label.
- **Between steps** (also before the first timer): in the centre, two lines only: the exercise
  in large type and below it the kind with its settings ("AMRAP · 4 min", "EMOM · 5 min ·
  50 reps", "For Time · 30 reps"). Under them the progress bar. Above the buttons, one gray line for the timer just finished ("Jumping
  Jacks done · 5:00 · 50 reps"; "Squats skipped" for a skipped one and for one ended too early
  to be recorded; none before the first timer). Buttons: "Start" (tinted, as on
  the Training tab), below it "Skip" and "End Session" as plain gray text side by side. No drag
  handle; swipe down does nothing here.
  - "End Session" asks first: "End session?" — "Completed timers stay in your history." — "End
    Session" (destructive) / "Cancel". Then the summary appears.
  - "Skip" needs no confirmation and shows the next timer; skipping the last one ends the session.
  - **Before a loop** (the next timer is the first of the loop's first round): instead of the two
    lines, the loop as the [Session Editor](#session-editor-sheet) draws it, read-only: the rail
    with "3×", one block per timer and, if the loop has a rest, the row "Rest between rounds ·
    15 sec". A loop too long for the space scrolls; a short one stays centred. Progress bar, gray
    line and buttons as above.
- **Running step:** the timer's own screen ([EMOM](#emom-timer), [AMRAP](#amrap-timer),
  [For Time](#for-time-timer)) with its countdown, gestures, signals and
  [Watch sync indicators](#watch-sync-indicators). Swipe down ends this timer only; the hint
  line "Swipe down to end this timer" is at the bottom, the progress bar under the total time. When the timer ends,
  the between-steps screen (or, inside a loop, the changeover or the loop rest) replaces it
  directly: no completion sound, no confetti, no single-workout summary.
- **Changeover:** after a completed timer inside a loop when another timer of the loop follows
  without a rest. For 2 s: "NEXT" in small gray capitals, the exercise in large type, the kind
  with its settings, "Round 2 of 3" and the progress bar. No buttons, no drag handle; swipe down
  does nothing. Then that timer starts by itself, with its countdown, so the athlete has 5 s to
  change position. (A changeover that ran out while the app was in the background leads to the
  between-steps screen instead.) A timer that was stopped early or ended too early to be
  recorded leads to the between-steps screen, not to a changeover.
- **Loop rest:** after a round's last timer when another round follows and the loop has a rest.
  A gray ring counting down with "REST" and the time, below it one gray line "Then Push-ups ·
  AMRAP · 4 min" and the progress bar. No buttons: swipe down skips the rest, with the drag
  handle and the hint "Swipe down to skip the rest" at the bottom. When the rest is over or skipped, that timer
  starts by itself, with its countdown. (A rest that ran out while the app was in the background
  leads to the between-steps screen instead.) A skipped timer is not followed by a rest.
- **VoiceOver:** ending a running timer and skipping a rest are also offered as the actions
  "End timer" and "Skip rest".
- **End of the session:** completion sound and, if enabled, confetti for 3 s, once, after the
  last timer, when every timer was completed. Not when a timer was skipped or stopped early,
  and not when the session was ended with "End Session".
- **Session summary:** header "Summary" with "Name · 7 of 8 timers" (timers completed or stopped
  early, of all). Cards: Total Time (the active time: timers and loop rests, without the waits
  between timers) and, when the Watch tracked the session, Active Calories, Avg Heart Rate and
  Max Heart Rate in a grid of two columns ("--" while Watch data is pending). Then every timer in running order with its kind colour, exercise and result
  ("4:00 · 9 rounds"; "· stopped early" appended; "Skipped" in gray), a loop's timers under
  "ROUND 1", "ROUND 2" … Without a Watch: footer "Connect Apple Watch for heart rate and
  calories". "Open Health" above "Done" once the Watch's data arrived; "Done" (prominent) closes the runner.

### Stats

- Period picker (segmented): 7 Days / Month / 6 Months / Year.
- Summary cards side by side: Total Time (minutes, clock icon, teal); Workouts (count, flame icon,
  orange) with the period's unit text ("last 7 days" …).
- Muscle Group card: four columns Full / Upper / Lower / Core with time ("N min" / "N hr").
- Activity chart: blue gradient bars; x-axis weekday (7 Days), day number (Month), "Jan" (6 Months),
  "J" (Year).
- "All Workouts" card-style link; "By Exercise" cards "N min · N workouts · N reps" → filtered list
  titled with the exercise name.
- Empty state: "No Workouts Yet" — "Complete a workout to see your stats".

### Workout Lists

- WorkoutRow (card style): exercise name, kind pill, "date · N min · N reps/rounds"; For Time
  shows the finish time as M:SS instead of "N min". Hold shows its duration as M:SS and neither
  reps nor rounds. A workout stopped early shows its active
  time as M:SS and ends with "· stopped early" ("2:43 · 5 rounds · stopped early"; For Time
  without a rep count). A step of a session carries a third line with a calendar glyph and the
  session's name.
- Tap row → [Workout Log Editor](#workout-log-editor). Edit button → swipe-to-delete (no confirmation).
- All Workouts empty: "No Workouts" — "Complete a workout to see it here".

### Workout Log Editor

- Sheet with a Form: read-only Date, Time, Exercise, Duration (M:SS for For Time and Hold), Type (grayed);
  wheel for Reps (1–999; EMOM, For Time) or Rounds (1–99). Toolbar Cancel (xmark) / Save (checkmark).
  A Hold has no wheel and no Save: the sheet is read-only.

### Settings

- **Audio:** "Sound" toggle; "Cheer on Completion" toggle (only while Sound is on).
- **Visuals** (toggle cards): Launch Animation, Confetti, Smooth Animations, Show Reps in Center.
- **Manage Your Data:** Clear Workout History / Clear Timer Presets / Clear Sessions / Clear All Data, each with a
  count, disabled when empty, confirmation alert ("… This action cannot be undone."); save failure
  alert "Failed to save changes. Please try again." "Clear Sessions" also clears the week plan.
- **About:** version (build), GitHub link, Privacy Policy link, Acknowledgments sheet.

## Watch App

- **Preset list:** sorted like the iPhone. Leading swipe → Edit; trailing swipe (full swipe allowed)
  → Delete without confirmation; "+" at the bottom; empty state "No presets" — "Create one to get
  started". Tapping a preset starts it.
- **Preset editor (sheet):** "Timer Type" buttons EMOM/AMRAP/For Time/Hold in a 2×2 grid; Digital Crown steppers
  (with haptic detents) for duration 1–60 min (not for For Time; Hold: 0:10–10:00 in steps of 5 s) and reps (For Time: 1–999; none for AMRAP and Hold); interval text; "Exercise" row → flat list with
  name, muscle group and a checkmark. Kind and exercise follow each other as on the iPhone; while
  the kind is Hold, only holds are listed.
- **Workout:** silent countdown with "Get ready" (tap hides it). Paged layout: controls page (End,
  Pause/Resume; resuming jumps back) to the left of the metrics page: TOTAL, INTERVAL (orange in
  the last 3 s) and REPS for EMOM / ROUNDS for AMRAP (tap to count), live heart rate and ACTIVE KCAL.
  For Time: ELAPSED counting up (FINISH once done) and target REPS; tap the metrics page to
  declare done. Hold: TOTAL only; tapping the metrics page does nothing. Pause and
  End stay on the controls page.
  "DONE" at the end until End is pressed. No sounds, no haptics, no confetti, no summary.
- **iPhone-started:** "Starting…" until ownership is settled.
- **Session (iPhone-started):** a step runs like an iPhone-started workout, without "DONE" at its
  end: its screen closes by itself. Between steps, over the timer list: "UP NEXT", the exercise,
  "AMRAP · 4 min", in a loop "Round 1 of 3", under them the session's progress bar as on the
  iPhone (thin, finished segments dimmed), and "Start on iPhone" at the bottom. Before a loop:
  "UP NEXT", "3 × 5 timers", "First: Pull-ups". During a loop
  rest: "REST" with the countdown, "Then Push-ups" and the progress bar. During a changeover:
  "NEXT", the exercise, "For Time · 12 reps" and "Round 2 of 3". If a step runs on the iPhone only (the Watch
  didn't get its start): "NOW", the exercise and "Running on iPhone". A page
  to the left, as for a timer's controls, has one button, "End" (red ✕), with "Saves the workout
  on this Watch": it ends the session; the iPhone shows the summary as soon as it hears of it. After the last
  step: "DONE" with the session's name until "End" is pressed. Shown only when the Watch tracks
  the session.
