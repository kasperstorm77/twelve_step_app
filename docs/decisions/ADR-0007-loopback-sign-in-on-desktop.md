# ADR-0007 — Loopback sign-in on desktop, no web build

**Status.** Accepted.

**Context.** `google_sign_in` has no desktop implementation, and Google allows native desktop apps to receive the answer on `127.0.0.1`.

**Decision.** Every desktop platform uses the loopback flow. There is no web build, since it would need its own sign-in and storage.

**Consequences.** The desktop client id and secret identify the app and stay out of Git. Code asks `PlatformHelper.isDesktop`, not one platform.
