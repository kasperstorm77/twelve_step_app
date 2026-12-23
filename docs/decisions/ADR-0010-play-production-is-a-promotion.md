# ADR-0010 — Play production is a promotion of an uploaded build

**Status.** Accepted.

**Context.** Play gives a tester the build from the highest track they belong to, so a forgotten release on `internal` hides a newer one. An upload script that takes a track name can reach production by a typing error.

**Decision.** `upload-aab-to-play.sh` sends to the closed `alpha` track only, reads the tracks back and fails when `internal` holds an active release. `promote-play-release.sh` puts a version code Play already holds on production; it uploads nothing and writes only with `--yes`.

**Consequences.** A production release on Play is always two steps, and what customers get is the exact bundle that was uploaded and read back.
