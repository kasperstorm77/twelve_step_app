---
name: iphone-never-simulator
description: Try the app on the owner's connected iPhone, never in a simulator
metadata:
  type: feedback
---

The owner wants the app tried on the connected iPhone and never in a simulator, so do not boot, attach or build for one.

**Why:** the owner's order, December 2026: "never a simulator, always use the connected iphone".

**How to apply:** find the phone with `flutter devices` and build for it. Look first whether the app is on it. If it is, it holds the owner's own data: look and navigate, but save, delete, restore and sync nothing. If it is not, install a build, sign in with the owner's Google test account only, and remove the app afterwards. The phone keeps the Google sign-in when the app is removed, so a build with demo data must not be able to sign in. Every Flutter app there runs as `Runner.app/Runner`: close ours by the path that the install prints, never by that name. If no phone is connected, say so and leave the check open.
