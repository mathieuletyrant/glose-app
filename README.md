# Glose

Understand English in one gesture, anywhere on the iPhone, without leaving the app you are in. Select a sentence in
a mail, a Slack message or a web page, touch **Partager > Glose**: a panel slides over the app with the translation,
then what the sentence means *here*: its tone, and each idiom, piece of jargon or acronym explained.

A *glose* is the explanation of a difficult word. The interface is in French, for a French speaker who works in
English.

## What it does today

- **The share extension**: "Partager > Glose" on any text. The panel shows the passage, its translation, its tone
  and its expressions; **Copier** copies the translation, **Écouter** says the passage out loud in English.
- **Two engines, one panel.** Apple's Translation answers at once when English and French are installed on the
  iPhone (free, offline). A fast model, called through OpenRouter, then gives the translation in context and the
  explanation in one call, and replaces Apple's.
- **Without network**, or with **Textes pro en local** on, the iPhone's own model (Apple Intelligence) explains
  instead, when the iPhone has it. Nothing leaves the device then.
- **The provider is yours**: OpenRouter by default, with your key, kept in the Keychain. Any address that speaks
  OpenAI's chat completions works too (Ollama on a home server, with or without a key).

## Settings

The app is its Settings screen.

| Setting | Values | Default |
| --- | --- | --- |
| Traduction | **Auto**: Apple at once, then the model refines. **Apple**: Apple alone, no explanation. **LLM**: waits for the model. | Auto |
| Clé d'API | The provider's key. Needed for OpenRouter, optional elsewhere. | none |
| Modèle | The model's id at the provider. | `google/gemini-3.5-flash-lite` |
| Adresse | The provider's address, up to its `/v1`. | `https://openrouter.ai/api/v1` |
| Ce mois-ci | What the calls cost this month, in dollars (OpenRouter only: it is the one that says). | |
| Langue | The explanations' language: Français, or Anglais simple. | Français |
| Textes pro en local | The provider is never called; the iPhone's own model explains. | off |

**Essayer sur une phrase** opens the panel on a sample passage, to check the key and the model.

## Where it is going

The share extension is the first way in. Next, in order: reading a screenshot or a photo in the extension; the
Action button ("Expliquer l'écran": capture, read the text on the iPhone, touch the line to explain); the lexicon and
its daily review; the context glossary on iCloud Drive; TestFlight from the CI.

## Working on it

```sh
pnpm check   # SwiftFormat and SwiftLint, pinned in apps/ios/tools.env (static binaries, Linux or Mac)
pnpm test    # GloseCore's tests: the engine on recorded answers, no network (any Swift 6.2 toolchain)
pnpm format  # applies SwiftFormat

cd apps/ios && xcodegen generate && open Glose.xcodeproj   # the app, on a Mac with Xcode 26
```

The Xcode project is generated from [`apps/ios/project.yml`](apps/ios/project.yml) and not committed. To run on your
iPhone, the App Group `group.com.mathieuletyrant.glose` must exist in the developer account (Xcode's automatic
signing creates it); Apple's translation and Apple's model answer on a real iPhone only, not on the simulator.

The CI (`.github/workflows/ci.yml`) lints and tests on Linux, then builds the app on macOS with warnings as errors,
runs its tests on a simulator and posts the screens' screenshots on the PR, in light and in dark.

[`AGENTS.md`](AGENTS.md) holds the rules no check catches, [`GLOSSARY.md`](GLOSSARY.md) the words.
