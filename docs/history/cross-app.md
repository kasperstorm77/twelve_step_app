# History: data shared with Emotional Sobriety

## Rules

#### Test files
- DO: capture test files from the other app's own builder. Files written by hand used UTC times no device produced, so both suites passed while nothing could be imported.
- DO NOT: write enum values as numbers by memory in a test file. `'column': 0` decoded to a wrong record without an error.
- DO: check the test's own assertion before calling the contract broken. `toString()` on the other app's models gives no fields, and "æ" does not match "Æ".

#### Shared shape
- DO: write instants in UTC with a zone. A bare `DateTime.now()` was refused for the whole file.
- DO NOT: convert the ritual `date` to UTC. An early ritual moves to the day before.
- DO: keep `sortOrder` contiguous from zero over active and inactive items. One gap makes the other app refuse the whole file.
- DO: archive active pairs above five, and take the source from a second reading. Dropping them loses the person's work, keeping them makes the next file invalid.

#### The gate
- DO NOT: weaken `verify-cross-app-recovery.sh` when it fails. Version 2.3.7 went out without it on a one-time order of the owner, which is used up.

## Done, newest first

2026-08-26 | gate | The gate is green both ways; the probe also asserts that the other app refuses this app's file as an automatic restore | 3548005
2026-08-09 | scoped import | A file from the other app is a manual import only, replaces the five shared sections and leads to one new native backup | 45ceeb9, 17667ac
2026-08-07 | gate | `verify-cross-app-recovery.sh` runs a live export through the other app's validator and imports theirs | 274610c
2026-08-06 | import | Emotional Sobriety files can be imported after a dialog that names each dataset; deleting a ritual item closes the gap in the order | 41cde38
2026-08-06 | connected fear | Pairs carry the connected fear, and shared records write zoned times | 9a02cf0
2026-08-01 | reading fields | The ritual models carry the reading source and the stored reading | 3c6a334
