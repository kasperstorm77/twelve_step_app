# Evening Ritual — area rules

Nightly 10th-step inventory: `ReflectionEntry` records of a fixed
`ReflectionType`, plus one per-day "thinking focus" slider. See
[architecture.md §1.4](../../docs/architecture.md).

## Frozen
- **Type IDs:** `ReflectionEntry`=5, `ReflectionType`=6. Box:
  `reflections_box`, keyed by `internalId`.
- **`ReflectionType` is serialized by ordinal index in BOTH Hive and
  JSON** — append new values only; reordering corrupts history. Adapter
  defaults unknown bytes to `resentful`.
- **JSON key:** `reflections` — **no legacy alias**. `date` serializes
  as a 10-char `YYYY-MM-DD` string.

## Rules
- **The "thinking focus" slider is not its own model.** It's a
  `ReflectionEntry` with `thinkingFocus != null` (placeholder type
  `godsForgiveness`). Assume **one per day**. Code everywhere
  distinguishes regular entries (`thinkingFocus == null`) from it;
  counts/badges exclude it. Slider UI is 0.0–1.0; storage is int 0–10
  (`(value*10).round()`).
- **Editing/deleting is gated to today** in the form tab (past days are
  read-only). The list tab's delete-day action can clear any date.
- **An entry belongs to the day it was begun.** A form open over midnight stays
  open and is saved on that day; then the page moves to today. Typed text goes
  only when the person saves, cancels, or deletes the entry being changed: the
  form keeps one draft per day, and `UnsavedDrafts` keeps them while another
  tool is open and over a restore. The page then opens on the draft's day. An edit without a
  change is not kept, and another entry's pencil waits while a form is open.
  [test/evening_ritual_form_test.dart](../../test/evening_ritual_form_test.dart)
  guards this.
- Opening the form tab **for today** auto-creates a default thinking-focus
  entry (5) if none exists — so a today entry can appear just from
  viewing.
