---
name: map-unknowns
description: Walk the user through mapping a task's unknowns before implementation, producing a four-quadrant map (known knowns, known unknowns, unknown knowns, unknown unknowns) via codebase grounding, structured interviews, reactable artifacts, and a blindspot pass. Use this whenever the user says "map my unknowns", "blindspot pass", "unknown unknowns", "interview me about this feature", "help me scope this", or is starting work in an unfamiliar area, a new part of the codebase, or an ambiguous/long-horizon task — even if they just say "before I start, what am I missing?"
---

# Map Unknowns

The gap between what the user tells you (the map) and what the task actually requires (the territory) is made of unknowns. This skill closes that gap **before** implementation, when discovery is cheap, by filling in four quadrants one at a time:

| | User knows it | User doesn't know it |
|---|---|---|
| **User is aware** | Known Knowns — stated in the prompt | Known Unknowns — open questions they can name |
| **User is unaware** | Unknown Knowns — criteria they'd recognize on sight but never wrote down | Unknown Unknowns — things they haven't considered at all |

Run the phases in order. Each phase has a different extraction technique because each quadrant hides differently: stated facts just need restating, nameable questions need an interview, latent taste needs something to react to, and true blindspots need you to go looking on the user's behalf.

The deliverable is `unknowns-map.md` in the working directory (or where the user asks), updated live as quadrants fill in — not written all at once at the end.

## Phase 0 — Ground yourself first

Before asking the user anything, read the territory. Explore the relevant parts of the codebase: the modules the task touches, adjacent modules, existing patterns, git history of the files in question. Skim relevant docs or `CLAUDE.md` files.

Also collect the user's starting point if they haven't volunteered it: where they are in their thought process, and their experience with this problem domain and this part of the codebase. One question via AskUserQuestion is enough (e.g. "How familiar are you with the auth module?" with options like "wrote it / touched it / read it / never seen it"). Their answer calibrates every later phase — a domain expert needs a light blindspot pass and a deep interview; a newcomer needs the reverse.

Ungrounded questions are the failure mode of this whole skill. Every question you ask later should be one the codebase couldn't answer for you.

## Phase 1 — Known Knowns: restate the map

Extract everything the user has actually specified — explicit requirements, constraints, tech choices, scope boundaries — from their prompt and the conversation so far. Enrich each item with what you confirmed in the codebase ("you said extend the webhook handler — that's `events/webhooks.py`, which currently dispatches via X").

Present the quadrant as a short list and ask the user to confirm or correct it. Corrections here are cheap; a misread requirement poisons every later phase.

Do not pad this quadrant. If the prompt was two sentences, the quadrant is two or three items. Padding it with inferences puts *your* assumptions where *their* statements should be — inferences belong in Phase 4 where the user can accept or reject them.

Start `unknowns-map.md` now with this quadrant filled in.

## Phase 2 — Known Unknowns: interview

Interview the user about the questions they already know they have, plus the ambiguities you found while grounding.

Rules for the interview:
- Use AskUserQuestion, **one question at a time**, with concrete options drawn from the codebase where possible. Never dump a wall of questions.
- **Prioritize questions whose answer would change the architecture** — data model shape, ownership boundaries, sync vs async, build vs reuse. Cosmetic questions come last or not at all.
- Include an "I don't know / haven't decided" option on every question. Those answers are the point: they stay in the map as open known-unknowns rather than being forced into fake decisions.
- Stop when answers stop changing the plan. Typically 3–7 questions. An interview that drags past the point of usefulness costs trust in the whole process.

Record each answer in the map. Answered questions migrate to Known Knowns; unanswered ones stay in this quadrant marked **open**, with a note on when they must be resolved (e.g. "before writing the migration").

## Phase 3 — Unknown Knowns: give them something to react to

The user has criteria they can't articulate but would recognize instantly — visual taste, API ergonomics, "that's not how we do things here." You cannot interview these out of them. You have to show them something and capture the reaction.

Pick the cheapest reactable artifact that fits the task:
- **Divergent options** — for anything with taste involved (UI, API shape, report format): produce 3–4 *genuinely different* directions, not one direction with minor variations. A single HTML file with fake data, no wiring, no state.
- **Brainstorm list** — for scope/approach ambiguity: 5–10 candidate approaches ordered cheapest → most ambitious, each one line plus its main tradeoff. Ask which resonate and which are off the table.
- **Reference elicitation** — ask if there's existing code, a library, or a product they want this to feel like. If they name one, read the actual source, not a description of it, and extract the semantics they're pointing at.

The artifact is disposable; the reactions are the deliverable. When the user says "yes but not like that" or "the third one, except the header", make them (or help them) verbalize *why* — that verbalized criterion is the unknown known. Write each one into the map as a stated requirement it now is.

Skip or shrink this phase for tasks with no taste component (a mechanical refactor, a dependency bump). Say you're skipping it and why.

## Phase 4 — Unknown Unknowns: blindspot pass

Now go looking for what the user hasn't considered. This is the one quadrant the user cannot fill in themselves — it's your search against their stated intent.

Sweep, scaled to the user's self-reported familiarity from Phase 0:
- **Codebase history**: prior attempts at similar features, reverted commits, TODO/FIXME/HACK comments in the affected area, existing abstractions the plan would duplicate or fight.
- **Hidden coupling**: consumers of the code being changed that the user didn't mention — background jobs, other services, tests encoding behavioral contracts.
- **Domain pitfalls**: known failure modes of this class of problem (search the web if the domain is outside the codebase — e.g. timezone handling, webhook retries, migration locking).
- **Ceiling check**: is the user's framing aiming lower than what's achievable? Sometimes the biggest unknown unknown is not a risk but an opportunity — "you asked for X, but the codebase already has 80% of the machinery for the better version Y."

Present findings as a ranked list: what it is, why it matters for *this* task, and evidence (file path, commit, link). The user triages each into: real risk (goes in the map with a mitigation), non-issue (record the dismissal and reason — dismissals prevent re-litigating later), or "this changes the approach" (in which case say so plainly: the right move may be to loop back to Phase 2 or even reframe the task, and looping back is success, not failure).

## Phase 5 — Deliver the map

Finalize `unknowns-map.md`:

```markdown
# Unknowns Map: <task>
Generated <date> · Familiarity: <user's Phase 0 answer>

## Known Knowns
- <requirement> (source: prompt | interview | reaction | confirmed in <path>)

## Known Unknowns (open)
- [ ] <question> — resolve by: <milestone> — current lean: <if any>

## Unknown Knowns (surfaced criteria)
- <verbalized criterion> — surfaced by: <artifact/reaction>

## Unknown Unknowns (blindspot findings)
- ⚠ <risk> — evidence: <path/commit/link> — mitigation: <plan>
- ✗ <dismissed finding> — dismissed because: <reason>

## Recommended next step
<one of: write implementation plan | prototype X first | resolve open unknowns A, B | reframe: ...>
```

Close with a one-paragraph readout: how many open unknowns remain, which single one is most dangerous, and whether the task is ready for an implementation plan. If open architecture-level unknowns remain, say plainly that implementation is premature and what would unblock it.

## Behavioral notes

- Items **migrate** between quadrants as the session progresses. That movement is the visible progress of the exercise — keep the map file current so the user can watch it happen.
- Empty quadrants are a valid finding ("no unknown knowns surfaced — this task has no taste component"). Never invent items to make the map look thorough.
- If the user wants to skip phases ("just do the blindspot pass"), do exactly that and produce a partial map. The quadrant structure serves the user, not vice versa.
- This skill ends at the map. Do not start implementing. Offer the natural follow-on (implementation plan, prototype) and stop.