---
name: prd
description: >-
  Turn a rough feature idea into a rigorous PRD/spec through a code-grounded
  interview. Use whenever the user wants to spec or design a feature, write a
  PRD or requirements doc, plan a new feature or a change to an existing system,
  or turn a vague idea into something concrete — including casual phrasings like
  "help me think through building X", "I want to add Y to the app", "let's spec
  this out", "what should this feature do", or "design the Z flow". Trigger even
  when the user never says the words "PRD" or "spec". The skill reads the
  relevant code first, interviews the user with AskUserQuestion to drive out
  ambiguity, then writes an adaptively-structured PRD markdown doc.
---

# PRD Builder

Turn a half-formed idea into a spec precise enough to build from. The deliverable
is a single PRD markdown doc. You do not write code, plans, or issues — you write
the requirements another engineer (or another Claude) implements against.

The thing that makes a PRD worth writing is not the document, it's the
**interview** — the act of forcing every implicit decision out into the open
before code gets written. A weak PRD records what the user already said. A strong
PRD surfaces the dozen things they hadn't decided yet, makes them decide, and
writes down the answers. Your job is to be the interviewer who finds the gaps.

## The cardinal rule: don't ask what you can find out

Before you ask the user anything, you ground yourself in the codebase. Every
question you ask that the code already answers spends the user's patience and
trains them to skim. So the loop is always: **find out what you can → decide what
you reasonably can → ask only about what's genuinely undecided.**

Three buckets for every open point:

- **Code answers it** → read the code, write it into the PRD as fact. Don't ask.
- **You can reasonably decide it** → pick the sensible default, write it into the
  PRD's *Assumptions* section explicitly so the user can veto it. Don't ask.
- **Genuinely undecided** → product intent, user-facing behavior, hard-to-reverse
  choices, or real tradeoffs the code/conventions don't settle → **ask.**

Recording an assumption is not the same as guessing silently. The Assumptions
section is where you put every call you made on the user's behalf, so a wrong one
is caught in review instead of in production.

## Workflow

### Phase 0 — Ground in the code (always, first)

Before brainstorming or asking anything, read the relevant code. You're looking
for: the entities and their fields/states the feature touches, existing patterns
for similar features (so the new one fits), the integration points and where this
would plug in, current behavior you'd be changing, and naming/convention norms.

Spend real effort here — this is what lets you ask sharp, informed questions
instead of generic ones. Skim broadly, then read deeply where the feature lives.
If you can't find what a feature touches, that's itself a question worth asking.

### Phase 1 — Brainstorm and frame

Reflect the idea back in your own words and stake out the shape of it. Offer two
or three framings or approaches when the direction is open, and say which the
codebase nudges toward and why. This is divergent on purpose — you're widening
before you narrow. Keep it short; if the idea is already crisp, move on fast.
Don't drag a clear request through a brainstorm it doesn't need.

### Phase 2 — Ambiguity sweep (your own thinking, not the user's)

Run the feature against the checklist below and list — for yourself — every point
that's underspecified. Sort each into the three buckets above. The output of this
phase is a short, ranked list of the genuinely-undecided points: the ones worth
the user's attention, hardest/most-consequential first.

### Phase 3 — Interview with AskUserQuestion

Work through the undecided points in rounds. See "Running the interview" below
for the technique. Integrate each round of answers, then re-sweep — answers
routinely spawn new ambiguities ("oh, if it's per-org then who can edit it?").
Keep going until the remaining unknowns are either resolved or consciously
deferred as recorded open questions. Several rounds is normal and good; one round
that declares victory is the failure mode.

### Phase 4 — Converge and write

When ambiguity is down to noise, write the PRD (see "The document"). Then show it
and ask what's wrong — the first draft is a forcing function for the user's
reaction, not the final word.

## Running the interview

Use **AskUserQuestion**. It renders tappable multiple-choice questions, which is
the whole point: you don't ask open "what do you want?" questions, you propose the
plausible answers and make the user react to something concrete.

What good looks like:

- **Options are positions, not prompts.** Each option is a real candidate design,
  ideally informed by what you read in the code. The user picks or corrects — far
  faster and sharper than authoring an answer from scratch. (There's always an
  "Other" escape hatch for free text, so you're not boxing them in.)
- **Each option carries its tradeoff.** The label is the choice; the description
  is the one-line consequence. "Per-organization — shared across the team, one
  source of truth" vs "Per-user — each member configures their own."
- **Batch related questions**, a few per call, so the user answers a coherent set
  at once instead of being pelted one at a time. Don't cram unrelated decisions
  into one batch.
- **Lead with the consequential.** Decisions that constrain everything downstream
  (data model, ownership, sync vs async) go first — their answers reshape later
  questions.
- **Take a side and let them shoot it down.** Where the code or good sense points
  to an answer, mark it as your recommendation in the option description and say
  why. The user values being challenged over being rubber-stamped; a flat menu
  with no opinion is a missed chance to move faster.

### The three things to extract

This is the core elicitation move. For everything the user wants, pull out:

1. **Stated requirements** — what they literally asked for, made precise and
   testable. "Users can save a filter" is not yet a requirement; "a saved filter
   stores the active column filters and sort order, scoped per user" is.
2. **Implied requirements** — what the stated ones logically entail but the user
   didn't say. If they can save a filter, can they rename it? Delete it? What
   happens to a saved filter when the underlying column is removed? Surface each
   implication and confirm it — these are where specs quietly break.
3. **Not-implied / adjacent requirements** — capabilities sitting next to the
   request that aren't entailed but might be wanted. Sharing filters across a
   team, default filters, export. Name them and force an explicit in-or-out
   decision, so the non-goals are deliberate rather than discovered late.


Example of a well-formed question:

> **header:** State scope
> **question:** Who owns a saved filter view — where does it live?
> **options:**
> - *Per-user* — each member has their own; simplest, matches how `UserPreference`
>   already works. (recommended — fits existing pattern)
> - *Per-org, shared* — one set everyone sees; needs an edit-permission model.
> - *Per-user with org defaults* — users inherit org presets, can override; most
>   flexible, most to build.

Don't ask about anything Phase 0 settled. If you find yourself about to ask "does
this use the existing auth?" — go read whether it does.

## Ambiguity checklist

Sweep the feature against these. Not every line applies to every feature — that's
expected. The value is in catching the ones that do and would otherwise stay
silent until implementation.

- **Scope & non-goals** — what's explicitly in, and what's explicitly *out* this round.
- **Actors & permissions** — who triggers it, who can see/edit, what roles differ.
- **Entry points & triggers** — how it starts: UI action, API call, schedule, event.
- **Data model** — new entities/fields, types, required vs optional, defaults, relations.
- **States & lifecycle** — what states a thing moves through; legal transitions; invariants.
- **Happy path** — the main flow, step by step, end to end.
- **Edge & error cases** — empty, duplicate, conflicting, oversized, missing, concurrent.
- **Failure & recovery** — what happens when a dependency fails; retries; partial state.
- **Concurrency & ordering** — races, idempotency, what if it runs twice or out of order.
- **Sync vs async** — does the user wait, or is it backgrounded; how do they learn it's done.
- **Validation rules** — what's accepted/rejected and the exact boundary.
- **Backwards compat & migration** — existing data, in-flight work, rollback.
- **Performance & scale** — expected volume, limits, pagination, what "too big" means.
- **Security & privacy** — authz checks, sensitive data, audit needs.
- **Dependencies & integrations** — external services/systems, and their failure behavior.
- **Observability** — what to log/metric, how you'd debug it in prod.
- **Success criteria** — how anyone knows it works; acceptance conditions; what "done" means.
- **Rollout** — flag, phased, all-at-once; who gets it first.

## The document

Write a single markdown file. **Sections are adaptive** — include the ones the
feature actually needs and drop the rest. A small UI tweak might be five sections;
a new subsystem might be fifteen. Don't pad a thin feature into a fat template,
and don't starve a complex one to fit a short one.

Always include, regardless of size:

- **Title + one-line summary** — what this is, in a sentence.
- **Problem / why** — what's broken or missing; why now. Without this the rest is unanchored.
- **Scope & non-goals** — the boundary. The non-goals matter as much as the goals.
- **Assumptions** — every decision you made on the user's behalf (the "you can
  reasonably decide it" bucket). This is the catch-net; keep it honest and complete.
- **Open questions** — anything still genuinely undecided and consciously deferred.

Pull in as the feature warrants, drawing on the checklist: requirements / behavior,
data model, states & transitions, API/interface, UX flow, edge cases & error
handling, dependencies, security, performance, observability, migration/rollout,
success criteria.

Writing rules:

- **State decisions as decisions.** "Filters are per-user." Not "filters could be
  per-user or per-org." The PRD records what was decided; alternatives that lost
  belong in a brief rationale note at most, not as live ambiguity.
- **Be concrete and testable.** "Reject names over 80 chars with a 422" beats
  "validate the name." A requirement someone can't verify isn't a requirement.
- **Cite the code** where the spec rests on existing behavior, so the reader can
  check it (file/symbol references are enough).
- **No filler.** Every line should constrain the implementation or explain why a
  constraint exists. Cut prose that does neither.

## Output location

Default to the repo's existing convention — look for a `docs/`, `specs/`, or
`rfcs/` directory and a slug pattern already in use, and match it. If none exists
or it's unclear, write to `docs/specs/<feature-slug>.md` and tell the user where
it went so they can move it. Confirm the path once if it's genuinely ambiguous;
don't interrogate them about file placement.