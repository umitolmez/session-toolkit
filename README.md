# session-toolkit

*[Türkçe](README.tr.md)*

A Claude Code plugin for working sessions. Its first skill, `harvest`, reviews a finished work session and proposes which skills, agents, hooks or rules to add, update or remove. You pick the numbers. Nothing is written before that.

## Why

The useful part of a session is often what went wrong: the flag that was silently dropped, the check that looked green but tested nothing, the step you had to explain twice. That knowledge is gone when the session closes, unless someone writes it down. This skill does the finding and the writing, and leaves the decision to you.

## How it works

```mermaid
flowchart TD
    A[You work in Claude Code] --> B[You run /session-toolkit:harvest]
    B --> C{Which sessions?}
    C -->|This one| D[Claude reviews the conversation]
    C -->|past| E[You pick up to three; Claude reads a short digest of each]
    D --> F[Numbered proposals with evidence]
    E --> F
    F --> G[You choose the numbers]
    G --> H[Only those are written]
    G --> I[Decisions go to a ledger, so rejected ideas are not proposed again]
```

Nothing runs on its own: there are no hooks and nothing is added to your settings. Run it before you close a session, so that Claude has the whole conversation.

### What gets proposed

- Every addition or update needs evidence from the session.
- It must be likely to happen again, and must not be documented already.
- A procedure or fix records the check that showed it works, or is marked "unverified". What was tried and did not work is kept too.
- Something seen once at low cost goes on a watch list. It becomes a proposal if it happens again.
- Removals have their own bar. Lines that are wrong, duplicated, contradictory or already enforced by a hook can be proposed, and so can a whole skill, agent, hook or command that was replaced or no longer works. The evidence comes from the session or from the files. Before removing, it checks that the other copy is there or that the hook really blocks.
- A whole file is never deleted for good: if git does not have its current content, it is moved to `~/.claude/session-harvest/removed/`.
- The table holds at most 5. Others that pass are listed under "Also passed". "Nothing worth keeping" is a valid result.
- Anything that loosens a safety rule or deletes a whole file is marked ⚠ and is not covered by "all". You must name its number.

### Where it goes

The first that fits: fix the source, update something that exists, a hook, a line in CLAUDE.md, a new skill, a new agent. Updates come before new files, because skills with overlapping triggers compete with each other.

## Install

You need Python 3.9 or later and git. There are no other dependencies.

In Claude Code's terminal:

```
claude plugin marketplace add umitolmez/session-toolkit
claude plugin install session-toolkit@umitolmez
```

To remove it (the ledger stays in `~/.claude/session-harvest/` until you delete it):

```
claude plugin uninstall session-toolkit@umitolmez
claude plugin marketplace remove umitolmez
```

## Update

Auto-update is off by default for this marketplace. To turn it on, run `/plugin` in Claude Code, open **Marketplaces**, select `umitolmez` and turn on auto-update.

To update by hand:

```
claude plugin marketplace update umitolmez
claude plugin update session-toolkit@umitolmez
```

Then run `/reload-plugins`, or start a new session. To hear about important changes, watch this repository on GitHub and choose **Releases**.

## Use

| Command | What it does |
|---|---|
| `/session-toolkit:harvest` | Reviews the current session |
| `/session-toolkit:harvest past` | Lists recent sessions of this project and reviews the ones you pick |

## Together with skill-creator

If Anthropic's `skill-creator` skill is available, new skills and large rewrites are written with it. `harvest` decides what is worth keeping and where it belongs. The evals of `skill-creator` are not run without your permission, because they cost tokens and can start real work.

## Privacy

- The script runs locally, with no network access and no model calls.
- Decisions are stored in `~/.claude/session-harvest/ledger.jsonl`.
- `past` reads the transcripts that Claude Code keeps on your machine. The list and the digests are given to Claude in your current session. Common password and token patterns are removed first. This is best effort, so do not rely on it for secrets.

## Status

New. The script is tested with sample transcripts (`bash tests/test.sh`). There is no data yet on how much the proposals improve later sessions. Issues are welcome.

## License

MIT
