---
name: sibling-checkout
description: The Emotional Sobriety checkout beside this one is read-only unless the owner orders a change there
metadata:
  type: project
---

The release gate runs in `../emotional_sobriety`: it writes a temporary test there and removes it. Beyond that the checkout is only read.

**Why:** other sessions work in it, and the owner has once forbidden every operation on it.

**How to apply:** a change to a shared record needs both apps, so ask the owner first. If the gate stops half-way, look for a leftover test file there. See [[several-sessions]].
