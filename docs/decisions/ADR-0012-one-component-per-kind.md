# ADR-0012 — One component per kind

**Status.** Accepted.

**Context.** Each screen built its own version of the same things: nine ways to say that a list is empty, eighteen questions with two answers, three date badges. A fault corrected in one stayed in the others, and the same button looked different from tool to tool.

**Decision.** What looks or works alike is one widget. It lives in `lib/shared/widgets/`, or in the area's `pages/` when only that area has it. A second use turns the first into a component in the same change. A screen passes text and actions in; the look stays in the component. `test/shared_components_test.dart` searches `lib/` for what gives a copy away and names the component to use.

**Consequences.** A change of look is made once and shows everywhere, so it is checked on every tool that uses it. The test knows only the signs it is given: a new kind of component brings its own. Windows that change one thing are an `EditDialog`, those with nothing to save a `CloseDialog`; only their content belongs to the area. `test/readable_pages_test.dart` opens every page in both languages, on a small phone and with large text, and fails when a text is cut, too pale or broken within a word, or when the cards of a page do not line up.
