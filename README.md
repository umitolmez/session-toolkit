# session-harvest

*[Türkçe](README.tr.md)*

A Claude Code skill that reviews a finished work session and proposes which skills, agents, hooks or rules to add or update. You pick the numbers. Nothing is written before that.

## Why

The useful part of a session is often what went wrong: the flag that was silently dropped, the check that looked green but tested nothing, the step you had to explain twice. That knowledge is gone when the session closes, unless someone writes it down. This skill does the finding and the writing, and leaves the decision to you.

## How it works

```mermaid
flowchart TD
    A[You work in Claude Code] --> B{How does the session end?}
    B -->|You run /session-harvest| E[Claude reviews the full conversation]
    B -->|You just close it| C[SessionEnd hook puts it in a queue]
    C --> D[Next session in the same project: one-line reminder]
    D -->|You agree| F[Claude reviews a short digest]
    E --> G[Numbered proposals with evidence]
    F --> G
    G --> H[You choose the numbers]
    H --> I[Only those are written]
    H --> J[Decisions go to a ledger, so rejected ideas are not proposed again]
```

A `SessionEnd` hook cannot keep a session open or ask you anything. That is why the question comes at the start of the next session. A `Stop` hook would not fit either, because it runs after every reply.

For the best result, run `/session-harvest` before you close. Claude then has the whole conversation, not only a digest.

### What gets proposed

- Every proposal needs evidence from the session.
- It must be likely to happen again, and must not be documented already.
- Something seen once at low cost goes on a watch list. It becomes a proposal if it happens again.
- There are at most 5 proposals. "Nothing worth keeping" is a valid result.
- Anything that loosens a safety rule is marked ⚠ and is not covered by "all". You must name its number.

### Where it goes

The first that fits: fix the source, update something that exists, a hook, a line in CLAUDE.md, a new skill, a new agent. Updates come before new files, because skills with overlapping triggers compete with each other.

### Example

| # | Action | Name | When it triggers | Evidence | Benefit |
|---|---|---|---|---|---|
| 1 | Update agent | test-runner | Any local test run | The dry-run flag was lost in zsh, so a real run started | High |
| 2 | New skill | ci-trial-run | "Try this on CI" | The same six steps were done twice | Medium |
| 3 | ⚠ Fix hook | commit-guard | Switching branches | It blocked a harmless command twice | Medium |

*An illustration, not real output.*

## Install

You need Python 3.9 or later. There are no other dependencies.

```
git clone https://github.com/umitolmez/session-harvest ~/.claude/skills/session-harvest
python3 ~/.claude/skills/session-harvest/scripts/harvest.py install
```

The second command adds two hooks to `~/.claude/settings.json` and makes a backup first. It is optional: without it, `/session-harvest` works and you get no reminders.

To remove it:

```
python3 ~/.claude/skills/session-harvest/scripts/harvest.py uninstall
rm -r ~/.claude/skills/session-harvest ~/.claude/session-harvest
```

## Use

| Command | What it does |
|---|---|
| `/session-harvest` | Reviews the current session |
| `/session-harvest queue` | Reviews sessions that you closed without a review |

A session is queued if it has at least 3 messages from you and 10 tool calls. Change `MIN_PROMPTS` and `MIN_TOOLS` in `scripts/harvest.py` to adjust this.

## Together with skill-creator

If Anthropic's `skill-creator` skill is installed, new skills are written with it. `session-harvest` decides what is worth keeping and where it belongs, and `skill-creator` writes the skill. Its evals are not run without your permission, because they cost tokens and can start real work.

## Privacy

- The script runs locally, with no network access and no model calls.
- The queue and the ledger are stored in `~/.claude/session-harvest/`. The queue holds paths and counts, not conversation text.
- When you agree to a queue review, a digest of the session is given to Claude in your current session. Common password and token patterns are removed first. This is best effort, so do not rely on it for secrets.

## Status

New. The hooks and the script are tested with sample transcripts (`bash tests/test.sh`). There is no data yet on how much the proposals improve later sessions. Issues are welcome.

## License

MIT
