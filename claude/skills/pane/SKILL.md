---
name: pane
description: Reliably send input to tmux panes running interactive TUIs (another Claude Code session, a REPL, fzf, an agent in a split pane). Use this skill whenever a task involves tmux send-keys, messaging another agent or Claude Code instance in a tmux pane/window/session, driving a REPL in another pane, or any cross-pane input delivery — even if the user just says "tell agent-b to..." or "send this to the other pane." Also covers two-way agent conversations - signing messages with a reply path so the peer can respond, and running a multi-round exchange.
---

# pane — send input to tmux panes

Sending input to a tmux pane running a TUI has one hard rule and one tool.

## Hard rule

**Never combine text and Enter in a single `send-keys` call.** A combined
`tmux send-keys -t target "text" Enter` races the TUI's input handling: the
Enter arrives before the pasted text is processed and is silently dropped.
The message sits unsubmitted in the target's input box. Nothing errors.
**This failure is invisible to you — you will believe the message was sent.**

## The tool

Use `~/bin/send-to-pane` for all cross-pane messaging. Never write raw
`send-keys` for this. The script encapsulates the correct sequence:
type literally (`-l`) → sleep → submit Enter as a separate call.

```bash
# Standard: send and submit
~/bin/send-to-pane agent-b "run the failing test and paste the output"

# Slow TUI or long message: increase the delay
~/bin/send-to-pane -d 1.5 agent-b "<long prompt>"

# Type without submitting (staging input for the user to review)
~/bin/send-to-pane -n agent-b "draft message"
```

Target syntax is anything tmux accepts: pane id (`%3`), `session:window.pane`,
or a bare session name. The script validates the target exists and lists
available panes on failure (exit 2).

## Verification

Delivery is fire-and-forget from your side, so verify when it matters:

```bash
sleep 2 && tmux capture-pane -t agent-b -p | tail -20
```

If the message text is still visible in the target's input box, Enter was
dropped — resubmit with `tmux send-keys -t <target> Enter` alone.

## Agent-to-agent conversations (signatures + reply path)

When the target pane is another Claude/agent session and you expect a reply,
delivery mechanics alone aren't enough — the peer receives bare text in its
prompt with no sender, no return address, and no idea what response you want.

**Identify both ends first.** Run `~/.config/tmux/scripts/list-panes.sh` and
note the target's pane ID *and your own* (the `*` row) — the signature needs
your pane ID or the peer cannot reply.

**Compose as ONE line.** `send-keys -l` does not use bracketed paste, so a
literal newline in the message submits it early and fragments the rest into
separate prompts. Structure long messages inline instead: numbered items
`(1) ... (2) ...`, ALL-CAPS labels as section markers, `---` before the
signature. Use `-d 2` or more for long messages.

**Sign every message with a reply path.** End with the template:

```
--- SIGNED: <role/identity> @ tmux pane <your-pane-id> (<sess:win.pane>, <cwd>). REPLY PATH: respond with: ~/bin/send-to-pane <your-pane-id> 'your reply' (script handles the text-then-Enter split; never combine text+Enter in one send-keys).
```

Include the full script path AND the hard rule in the signature — the peer
likely does not have this skill loaded, and without the warning it will write
a racy raw `send-keys` whose Enter drops silently, stranding its reply.

**Tag the thread.** Prefix each message with a stable bracket tag
(`[PEER REVIEW]`, `[PEER REVIEW FOLLOW-UP]`) so multi-round exchanges stay
traceable in both transcripts.

**End with an explicit ask.** State exactly what response you want
("acknowledge receipt and say which findings you accept/contest") — an
untargeted message gets an untargeted reply. To terminate the loop, say so:
"no reply needed unless you contest."

**Receiving and verifying.** The peer's reply arrives in your session as an
ordinary user prompt — there is no inbox to poll. Treat its claims as claims:
if it says "file updated," re-read the file before acknowledging or building
on it. And verify your own sends each round (capture-pane below); a spinner
plus an empty input box in the target pane confirms submission.

## If you must use raw send-keys

Only when the script is unavailable. Two **separate tool calls**, not one
command chained with `&&` or `;`:

```bash
# Tool call 1
tmux send-keys -t agent-b -l -- "message here"
# Tool call 2 (separate Bash invocation)
tmux send-keys -t agent-b Enter
```

The split into two calls is load-bearing: the round-trip latency between
separate Bash invocations is what lets the TUI process the text before Enter
arrives (the script uses an explicit `sleep` instead). Chaining them removes
that gap and reintroduces the dropped-Enter race.

Always pass `-l` for the text — without it, tmux interprets words like
`Enter`, `Space`, or `C-c` inside your message as key names. Pass `--` after
`-l` so a message beginning with `-` is typed literally, not parsed as flags.

## Non-goals

- Plain shell prompts (a bare zsh/bash pane) don't strictly need the split,
  but the script is harmless there — use it anyway, don't special-case.
- This skill does not cover reading pane output beyond delivery verification;
  `capture-pane` orchestration patterns are out of scope.
- Not for sending control keys (`C-c`, `Escape`) — those are single
  `send-keys` calls with no text and need no delay.
