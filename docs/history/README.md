# History

What was done, what must stay so, and what was tried and failed, per area.

| File | Area |
| --- | --- |
| [sync-backup.md](sync-backup.md) | Storage, Drive, local backups, restore, sign-in |
| [cross-app.md](cross-app.md) | The data shared with Emotional Sobriety |
| [morning-ritual.md](morning-ritual.md) | Morning Ritual and Just for Today |
| [tools.md](tools.md) | The other tools, reminders, the app switcher |
| [ui-localization.md](ui-localization.md) | Languages, dates, names, help texts, screen edges |
| [release.md](release.md) | Stores, scripts, signing, released versions |
| [process.md](process.md) | Documents, agent instructions, repository layout |

## Look something up

Before a fix or a change, read the area's file: `## Rules` first, then `## Done, newest first`. Or search with several words, for example `rg -i "token|401|sign-in" docs/history`. Do not try again what a `- DO NOT:` line names, unless its cause has changed. When a rule and working code disagree, the code is right and the rule is corrected.

## The two kinds of line

- Under `## Done, newest first`: `YYYY-MM-DD | <task id or area> | <what was done, one sentence> | <commit hashes or ->`.
- Under `## Rules`: `- DO: …` or `- DO NOT: …`, with the reason, grouped by `#### sub-topic`.

A line is at most 600 characters. `python3 scripts/check-docs.py` checks this.

## Older entries

The full story up to August 2026 is in Git: `git show 3e954a5:docs/historic_implementation.md`.
