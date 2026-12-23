# ADR-0009 — One app name, a Danish one in the stores, and the fellowship is never named

**Status.** Accepted.

**Context.** The app had different names on the launcher, the window and the stores. A public page that names the fellowship, its initials or its books suggests an endorsement the app does not have.

**Decision.** On the device and on every screen the name is "12 Steps App" in both languages. In both stores, and in the text there, it is "12 Steps App" in English and "12 Trins App" in Danish. Nothing is ever added to a name. App texts, assets, store pages, the privacy policy and the README describe the ideas (step work, sponsor, inventory, amends, sobriety, higher power) without naming the fellowship. "Just for Today" is a name too and stays English.

**Consequences.** A Danish customer finds "12 Trins App" in the store and sees "12 Steps App" under the icon. Apple changes a store name only with a new version. `test/naming_rule_test.dart` holds the patterns and fails on a breach. Other documents describe a breach without quoting it, because the repository is public.
