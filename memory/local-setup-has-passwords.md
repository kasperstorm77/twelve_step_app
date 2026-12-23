---
name: local-setup-has-passwords
description: local_files/LOCAL_SETUP.md holds passwords in plain text; opening it puts them in the session's transcript
metadata:
  type: reference
---

`local_files/LOCAL_SETUP.md` contains the signing passwords and client secrets as plain text. `local_files/README.md` lists the same files without values, and `docs/deployment.md` has the setup steps.

**Why:** what a command prints stays in the transcript.

**How to apply:** do not open `LOCAL_SETUP.md`, and never search `local_files/` with a command that prints lines. If a step truly needs a value, the owner enters it.
