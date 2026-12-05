# AGENTS.md

Glose: an iPhone app that explains a text in any language in one gesture, from any app; [`README.md`](README.md) says
what it does and where it is going. Words: [`GLOSSARY.md`](GLOSSARY.md). What SwiftFormat, SwiftLint, the compiler and
the tests enforce is not repeated here: their messages say the rule.

| Path | Role |
| --- | --- |
| `apps/ios/GloseCore` | The engine, a Swift package: everything Glose does with a passage. Builds and tests on Linux. |
| `apps/ios/Shared` | The panel and the capture to touch, compiled into the app and each extension. |
| `apps/ios/Glose` | The app: the home, the lexicon, the Settings screen and the action "Expliquer l'écran". |
| `apps/ios/GloseShare` | The share extension: "Partager > Glose" on a text or an image. |
| `apps/ios/GloseTests` | The app's tests and the screenshots the CI posts on the PR. |

## Rules no check catches

- **The glossary's words, everywhere**: code, comments, commits. A concept it doesn't name, or a word that could mean
  two of its terms: ask the user which word, then add it to `GLOSSARY.md`. The interface is in French, the code and
  the docs in English.
- The API key lives in the Keychain (`SecretStore`), never in the defaults, a log or a fixture. A passage goes to the
  provider, and as an expression's context to the lexicon on the user's iCloud Drive, nowhere else; with "Textes pro
  en local" it goes to neither: it stays on the iPhone. A capture is read on the iPhone.
- **Reuse before writing**: a rule about a passage, a gloss or the settings lives in `GloseCore`, once, its test next
  to it; a view both the app and an extension show lives in `Shared`. A function the lint finds too complex is cut
  along the decisions it makes, each named in the glossary's words.
- An Apple framework the Linux toolchain lacks (Translation, FoundationModels, Security, Vision) stays behind a protocol of
  `GloseCore` and `#if canImport`: the engine's decisions are tested with fakes, on Linux; the real engines are
  checked on an iPhone (the simulator has neither Apple's translation nor its model).
- Comments carry what the code can't (why, a framework's quirk, a gotcha); a public declaration keeps a one-line doc.
- **Tests with every change**: each behaviour added or touched, a fix red first, and the edges (empty, missing,
  offline, a refused key, an answer that isn't the JSON asked for). Swift Testing. A provider's answer is a recorded
  fixture (`Tests/GloseCoreTests/Fixtures`), never the network. A screen added or changed gets its screenshot, in
  light and in dark (`GloseTests/AppScreenshots.swift`).
- No `.xcodeproj`, `Info.plist` or `.entitlements` is committed: `apps/ios/project.yml` is their source
  (`xcodegen generate`).
- A change to what Glose does or to its settings updates `README.md` in the same PR.

## Commits, PRs

- [Conventional Commits](https://www.conventionalcommits.org): `feat:`, `fix:`, `chore:`, `docs:`, `refactor:`.
- Once a task's code is committed and pushed with `pnpm check && pnpm test` green, open its PR unasked (a draft while
  the `ios` job is pending). It is yours until merged: subscribe to its activity, fix failing CI, answer every AI
  review finding (a fix, or a reply saying why not) and resolve its thread. A security or design finding stays open
  for the user, who hears why. The `ios` job's screenshots, posted on the PR, are the proof a screen looks right.

## Done

`pnpm check && pnpm test` green (the Stop hook runs them; `pnpm test` needs a Swift 6.2 toolchain on PATH, on Linux or
a Mac). The app itself builds in the CI's `ios` job, with warnings as errors.
