# 12 Steps App

A Flutter app for Android and iOS: six recovery tools and a reminders module on one offline-first Hive store, with one optional backup file in the person's own Google Drive. No backend. Code in a folder with its own `AGENTS.md` follows that file too.

## Replies

- Answer first, in plain words, at most five lines unless asked for more. No recap of the work, no tables.
- Say what changed for the person using the app, what was checked, and what is not done.
- Ask only for what the owner alone can give: a password, a sign-in, a permission, money, a product choice. One question, your recommendation first.

## The loop

1. **Take** the task: the owner's order, or else the first open one in [the plan](docs/implementation_plan.md). Read its area in [the history](docs/history/README.md), which says what not to try again.
2. **Prove** it: find the cause, and write the test that fails.
3. **Fix** it with the smallest change, in the one module that owns the behaviour. Search before you add a helper; extend the one that exists.
4. **Check** with the commands below. A change to stored data, backup, restore, sync, sign-in, deletion or a user-visible text gets a second look with the `review` skill.
5. **Close** it in the same change: the plan, one history line, and each document that describes the behaviour ([how](docs/quick_start.md#plan-and-history)).
6. **Release** the latest version when development is done, with the skill `release`. Everything is done before the first upload: checks, the round on both phones with Google sign-in, the pictures, and every task above "Nice to have". What is missing is done, not reported as left. The store scripts refuse until `release-preflight.sh --upload` passes; never go around them. This is the owner's standing order for every change to the app; never wait for another one, and never call a change done while people cannot get it.

- "Stop", "wait" or "halt" stops everything at once.
- Do what was asked and nothing more. A fault seen on the way becomes a task in the plan.
- A claim is checked in the turn it is made. Never report done before the checks are green.

## Commands

| Step | Command |
| --- | --- |
| After a clone or a model change | `dart run build_runner build --delete-conflicting-outputs` (skill `hive-model`) |
| Before any change is done | `flutter analyze`, `flutter test` (skill `tests`) |
| Export, restore or a shared record changed, and before a store upload | `bash scripts/verify-cross-app-recovery.sh` |
| Documents or memory changed | `python3 scripts/check-docs.py` |
| A skill added or removed | `./scripts/link-agents.sh` |
| May this be released, and what holds it | `bash scripts/release-preflight.sh` |
| Release, always when development is done | skill `release` |

## Where things are

- [docs/quick_start.md](docs/quick_start.md): which document owns what, and how to write them.
- [docs/architecture.md](docs/architecture.md): behaviour, data, layers and the index of decisions.
- `.agents/`: skills and hooks for every agent. `.claude/`: settings and subagents of one harness; its skills are links made from `.agents/`.
- [memory/MEMORY.md](memory/MEMORY.md): what earlier sessions learned. Check a note before you rely on it.

## Rules of the code

- **Stored numbers and names never change:** Hive type ids, field numbers, enum positions, box names, JSON keys. New ones come last, and a reader accepts their absence. A reader that throws wipes the box [ADR-0005].
- **One way out, one way in:** `SyncPayloadBuilder` and `BackupRestoreService`. A new box goes into `main.dart`, both of these and the test harness together [ADR-0003].
- **Every change to data goes through its area's service,** which then calls `AllAppsDriveService.scheduleUploadFromBox`. Pages do not write boxes.
- **Drive's data reaches the device only when the person asks;** a newer device uploads by itself [ADR-0002].
- **A record shared with Emotional Sobriety changes in both apps or not at all** [ADR-0006].
- **No backend,** no Firebase, no Drive scope beyond `drive.appdata`, no web build, nothing that bills [ADR-0001].
- **Every text in English and Danish** through `t(context, 'key')`, dates through `date_formats.dart`. "Just for Today" is never translated. The app is "12 Steps App" on the device and on its screens in both languages; its name in the stores is "12 Steps App" in English and "12 Trins App" in Danish, with nothing added [ADR-0009].
- **Never name the fellowship,** its initials or its books: not in the app, the stores, the documents, a commit or a reply [ADR-0009].
- **One component per kind:** what looks or works alike is one widget, in `lib/shared/widgets/`, or in the area when only that area has it. Look there before you build; extend it instead of writing a second one, and when a second use turns up, move the first to a component in the same change. New kinds go into `test/shared_components_test.dart`, which finds copies [ADR-0012].
- **Every screen** has the four app bar actions, a help text and `SafeArea(top: false, …)`, and sets no system bar colour.
- Remove dead code. No `TODO` without a task in the plan.

## Safety

- **Private files:** never open, search or change `NEVER_READ_THIS_FILE.md`, or any file whose name says it is private. When the owner orders a commit, it goes along unread.
- **Secrets:** `local_files/` holds keys and passwords. Never print or commit them. Its [README](local_files/README.md) says what each file is.
- **Git:** on `main`. The release of finished work, with its commit, push and version change, has the owner's standing order; any other commit or push waits for the owner's order. Stage by path, keep edits you did not make, never stash. No force push, no `--no-verify`, no destructive command without a clear yes.
- **Authorship:** no AI tool or its maker is named as author in a commit, pull request, file or document.
- **The owner's data and settings** are never changed to make a check pass.
- **Other repositories** beside this one are read-only.
