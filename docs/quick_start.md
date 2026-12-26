# Quick start

## Run it

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

A fresh clone first needs the platform folders and the files in `local_files/`, see [deployment.md](deployment.md#a-new-machine). After a clone, `./scripts/link-agents.sh` links the shared skills for Claude Code.

## Which document owns what

| Document | Owns |
| --- | --- |
| [architecture.md](architecture.md) | What the app does, its data, its layers, the index of decisions |
| [deployment.md](deployment.md) | Setup, keys, sign-in clients, stores, store pictures |
| [implementation_plan.md](implementation_plan.md) | Open work |
| [history/](history/README.md) | Done work, and what not to try again |
| [decisions/](architecture.md#10-decisions) | Decision records, and the [owner's orders](decisions/owner-orders.md) |
| [technical_research.md](technical_research.md) | Outside facts the code relies on |
| [play_store-retain/PLAY_STORE_DESCRIPTIONS.md](play_store-retain/PLAY_STORE_DESCRIPTIONS.md) | The store texts |
| [`release.md`](../release.md) | The release notes customers read |
| [`PRIVACY_POLICY.md`](../PRIVACY_POLICY.md) | Points to the policy on the web page |
| [`README.md`](../README.md) | The public front page |
| [`AGENTS.md`](../AGENTS.md), `lib/<area>/AGENTS.md` | How agents work here, and each area's rules |
| [`memory/`](../memory/MEMORY.md) | What an agent learned that no document holds |

## Writing documents

- **D1.** Say what is built, in the present tense. No dates, names, history or work status. The plan, history, decisions, research and release notes are the exceptions, each for its own kind.
- **D2.** When a document and the code disagree, the code is right: correct the document in the same change. When the code falls short of a decision, that is a task in the plan.
- **D3.** A fact stands in one document; the others link to it. Cite a decision as `[ADR-NNNN]`.
- **D4.** The repository is public. Keys, personal data and the names ADR-0009 keeps out stay out.

`python3 scripts/check-docs.py` checks links, dates, history lines and memory notes.

## Plan and history

- **A task** has an id in words, one row in the index, and a block with **What**, **Why**, **Done when** (boxes to tick), **State** and **Next**, and a **Root cause** once it is proven.
- **Level:** `hard` can lose data or crosses devices, `routine` is text, documents or tooling, `standard` is the rest.
- **State:** open, cause proven, built, proven on device, waits for the owner, or waits for the store, when nothing is left but what the store does or shows.
- **What holds a release:** every task above "Nice to have" in another state than "waits for the store"; `scripts/release-preflight.sh` reads it from the index.
- **Order:** bugs first, then need to have, then nice to have, each from the top.
- **A fault found on the way** becomes a task at once, with what was seen. It is not fixed inside another task.
- **Closing:** when every box is ticked, the row and the block go, and one line goes to the area's file in [history/](history/README.md). A lesson becomes a `DO` or `DO NOT` line there, a choice becomes a decision record, a changed behaviour changes architecture.md.
