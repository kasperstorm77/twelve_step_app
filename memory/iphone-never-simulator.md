---
name: iphone-never-simulator
description: Try the app on the owner's connected iPhone, never in a simulator
metadata:
  type: feedback
---

The owner wants the app tried on the connected iPhone and never in a simulator, so do not boot, attach or build for one.

**Why:** the owner's order, December 2026: "never a simulator, always use the connected iphone".

**How to apply:** find the phone with `flutter devices` and build for it. It holds the owner's own data, so look and navigate, but save, delete, restore and sync nothing there. If no phone is connected, say so and leave the check open.
