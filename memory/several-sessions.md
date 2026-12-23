---
name: several-sessions
description: Other sessions can edit this same folder at the same time; find out before editing, committing or stashing
metadata:
  type: feedback
---

More than one session can work in this folder. A file that changed by itself, or a commit you did not make, is someone else's work.

**Why:** a stash or `git add -A` takes the other session's half-finished work with it.

**How to apply:** run `git status` before the first edit, keep edits you did not make, and stage by path. Ask before you undo anything you do not recognize.
