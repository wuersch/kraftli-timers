# ADR-0013: The language model plans a generated session, code builds it

- **Status:** approved
- **Date:** 2026-11-26
- **Deciders:** Michael Würsch

## Context and Problem Statement

A generated session ([UC-0016](../use-cases/UC-0016-generate-a-training-session.md)) must satisfy
rules the system checks: only library exercises of the chosen focus, none above the chosen level,
an estimated length within 10% of the chosen one, a valid session under
[UC-0013](../use-cases/UC-0013-compose-a-training-session.md), and a name of one to three words
that no other session has. A stored step needs exact numbers: a kind, an exercise id, a duration
in seconds and target reps; a loop needs rounds and a rest
([ADR-0011](ADR-0011-session-document-and-week-plan-record.md)). The estimated length adds these
up across loop rounds and includes a pace-based estimate for For Time steps.

The session comes from the on-device language model of Apple's Foundation Models framework. Small
on-device models are unreliable at arithmetic of this kind, and every request takes seconds.

How do the language model and the app's own code share the work of producing a proposal?

## Decision Drivers

- The hard rules of UC-0016 must hold for every proposal that is presented.
- A request to the model takes seconds; asking again because a rule was missed is expensive.
- The feature exists to experiment with the language model: it should make real choices and
  interpret the athlete's description, not only decorate a fixed result.
- No hand-maintained catalogue of session shapes. The exercise library will grow.
- The rules must be testable without a language model, which isn't available in the test host.
- The session and its name belong together and are regenerated together.

## Considered Options

- The model writes the whole session, with concrete durations and reps
- The model plans the session, code builds it
- Code generates the session from templates, the model names it and tunes weights

## Decision Outcome

Chosen option: **the model plans the session, code builds it**, because the hard rules then hold
by construction instead of by asking again, while the model still decides what the session
consists of.

- **The plan.** The model returns an ordered list of blocks. A block is one timer or a loop of
  timers. For each timer it chooses the exercise, the timer kind and a relative share of the
  session's time; for a loop also the rounds. The plan contains no durations, reps or rests.
  The kind it chooses counts only for a rep-counted exercise; see the builder.
- **Only eligible exercises can be chosen.** Before the request, code filters the library by focus
  and level. The response schema is built at run time and restricts the exercise field to that
  list (guided generation with a dynamic schema), so the model can't name anything else.
- **The builder.** Pure code turns the plan and the chosen length into `SessionElement` values:
  it distributes the time by the shares, derives reps from the time and the exercise's typical
  pace, and sets rounds and rests within the limits of UC-0013. The length is met by construction.
  A hold (an exercise held for time) always becomes a Hold timer with its share of the time and no
  reps, whatever kind the plan names, and a rep-counted exercise never becomes one (UC-0006).
- **The check.** The built proposal is still checked against every rule of UC-0016 before it is
  presented. A proposal that fails counts as "can't produce a proposal" (UC-0016 extension 4d).
- **The name.** The same response carries five name candidates. Code takes the first one of one
  to three words that no other session has. If none qualifies, that also counts as extension 4d.
  There is no separate request for names.
- **The description** goes into the prompt as the athlete wrote it. It can influence the plan
  only; the filter, the builder and the check don't read it.
- **On-device model only.** `SystemLanguageModel` is used. The Private Cloud Compute model of the
  iOS 27 SDK is not, because UC-0016 keeps the choices and the description on the device.
- **Seam.** The model sits behind a planner protocol with a production implementation and a
  silent one that returns a fixed plan, as for the other services. The filter, the builder and
  the check don't depend on the framework.

### Consequences

- Good, because focus, level and length hold by construction; a miss needs no second request.
- Good, because the rules live in pure code and are tested without the model.
- Good, because a name collision costs no extra request.
- Good, because the model still chooses exercises, order, kinds and structure, and is the only
  part that interprets the description.
- Bad, because the builder's rules (how a share becomes reps, when a rest is added) are ours to
  design, tune and maintain. They shape every proposal as much as the model does.
- Bad, because the model can't express exact numbers. A description such as "20 burpees every
  minute" can't be honoured, even though the session format could hold it.
- Bad, because the quality of plans and names can't be tested, and can change with an iOS update
  that ships a different model.
- Bad, because the list of eligible exercises is part of every request. A much larger library
  will need a shorter form of it to fit the model's context window.
- Bad, because five names instead of one make every response a little longer and slower.

### Confirmation

Tests of the builder and the check: for every combination of focus, length and level, and for
plans at the edges of the schema (a single block, the maximum rounds, only For Time timers, a
hold planned as another kind, an exercise without a pace), the built session satisfies the rules of UC-0016. Tests of the name
choice cover taken names and names of the wrong length. The planner itself is exercised by hand
on a device.

## Pros and Cons of the Options

### The model writes the whole session

- Good, because it needs the least code and uses the whole expressiveness of the session format.
- Bad, because the length rule depends on the model's arithmetic, so misses would be common.
- Bad, because every miss costs another request of several seconds, and repeated misses end in
  "can't produce a proposal".

### The model plans the session, code builds it

- Good, because the hard rules hold by construction and are testable without the model.
- Good, because the model makes the choices that rules can't: structure, variety, the description.
- Bad, because it needs a builder with rules of its own.
- Bad, because the plan is less expressive than the session format.

### Code generates from templates, the model names and tunes

- Good, because the result is fully deterministic.
- Bad, because the templates are the catalogue of session shapes that shouldn't be maintained.
- Bad, because the model contributes little, which defeats the purpose of the feature.

## More Information

- Requirements: [UC-0016](../use-cases/UC-0016-generate-a-training-session.md).
- Builds on [ADR-0009](ADR-0009-bundled-exercise-library.md) (muscle group, difficulty and pace of
  each exercise) and [ADR-0011](ADR-0011-session-document-and-week-plan-record.md) (the elements
  the builder produces).
- Verified against the iOS 27.2 SDK on 2026-11-26: run-time schemas with a restricted list of
  values, distinct errors for guardrail violation, refusal and unsupported language, and random
  sampling with an optional seed.
- Left to the implementation, because small and easily changed: how many times an unusable plan
  is requested again, and how a regenerated proposal is kept different from the previous one.
