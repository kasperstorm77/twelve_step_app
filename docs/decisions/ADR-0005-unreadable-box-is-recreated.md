# ADR-0005 — An unreadable box is recreated empty

**Status.** Accepted.

**Context.** A box that cannot be decoded would stop the app from starting.

**Decision.** `main.dart` deletes such a box and creates it empty. `settings` has no fallback.

**Consequences.** A decoder that throws on an old record wipes real data. New stored fields are therefore nullable or have a default, and type ids, field numbers, enum positions and box names never change.
