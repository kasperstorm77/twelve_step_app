---
name: prove-every-claim
description: Check every claim in the turn it is made; prove a cause before fixing it, and ask for the device's own error text
metadata:
  type: feedback
---

A claim about now (a test is green, a build is in the store, a file is unused) is checked by a command in the same turn, never repeated from a note or from earlier. What was not checked is said to be unchecked.

**Why:** a ritual that never reached Drive had a likely cause in the code, and it was the wrong one. The phone's own error text named the real one in a line (`docs/history/sync-backup.md`). A read-back has also shown a paused Play track as live.

**How to apply:** before a fix, find evidence that tells the possible causes apart. Before the final reply, check each claim it makes.
