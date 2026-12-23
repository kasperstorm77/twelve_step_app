# ADR-0006 — Five sections shared with Emotional Sobriety, proven both ways before a release

**Status.** Accepted.

**Context.** People move their work between the two apps as a JSON file. Both test suites once passed while real transfers failed, because the test files on both sides were written by hand with values no device produces.

**Decision.** The shared records are identical in both apps. `scripts/verify-cross-app-recovery.sh` builds a live export here, runs it through the other app's own validator, and imports theirs. It must exit 0 before a store upload; no option clears a release on one direction.

**Consequences.** A release needs the sibling checkout. A shared field changes in both apps or not at all. Test files are captured from real output.
