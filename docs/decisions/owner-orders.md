# Owner's orders

The owner's product, release and repository decisions that no document, decision record or script holds. A decision that a document or record takes over leaves this file.

## Product

- The app is in English and Danish only. (before 2026-08)
- Both stores have the same description, tools and pictures in the same order, where their rules allow. (2026-12-23)
- The app is offered in every country in both stores, the USA and Canada too. (2026-12-25)
- The privacy policy is the web page at storm-ish.dk. (2026-12-23)
- On Google Play the developer account is a trader, and that status does not apply to this app. (2026-12-23)

## Releases

- The latest version is always released when development is done; no release waits for an order of its own. (2026-12-26)
- Everything is done before a release: the round on both phones with Google sign-in, new store pictures, and all that the plan says is needed. The store scripts themselves refuse until it is so. (2026-12-26)
- A release goes to production: Google Play and the App Store for iPhone and iPad. The closed Play track and TestFlight are steps on the way, not releases of their own. (2026-12-23)
- A release goes to Google Play and Apple together. A test build may go to one of them alone. (2026-12-25)
- macOS and Windows are not released yet. (2026-12-23)
- A script may press "Submit for Review" at Apple as part of a release. (2026-12-23)
- Before a release the privacy policy and the store pictures get a thorough review. (2026-12-23)

## Repository

- Plan, history, decisions, research and memory follow the way `../meloa` does it. (2026-12-23)
- Documents in `docs/` say what is implemented now: no history, no text about the document. (2026-12-23)
- What every agent can use lives in `.agents/`; `.claude/` refers to it. (2026-12-23)
- Commits, pull requests, files and documents name no AI tool or its maker as author. (2026-12-18)
- Work is committed on `main`. A commit or a push outside a release waits for the owner's word. (before 2026-08, changed 2026-12-26)
