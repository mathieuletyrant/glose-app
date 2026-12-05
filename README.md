<div align="center">

<img src="docs/icon.png" width="88" alt="Glose" />

# Glose

**Understand any language in one gesture, anywhere on your iPhone.**

[![CI](https://github.com/mathieuletyrant/glose-app/actions/workflows/ci.yml/badge.svg)](https://github.com/mathieuletyrant/glose-app/actions/workflows/ci.yml)
![Swift](https://img.shields.io/badge/SwiftUI-iOS%2026-f05138?logo=swift&logoColor=white)
![Swift 6](https://img.shields.io/badge/Swift-6%20strict-f05138?logo=swift&logoColor=white)
![OpenRouter](https://img.shields.io/badge/LLM-OpenRouter%20or%20your%20own-4B4BC8)
[![License](https://img.shields.io/badge/license-Apache%202.0-blue)](LICENSE)

</div>

You read a mail, a Slack message or a doc in another language and one sentence resists. Select it, touch
**Partager → Glose**: a panel slides over the app you are in, with the translation at once, then what
the sentence means *here*: its tone, and each idiom, piece of jargon or acronym explained. A text that can't be
selected? Press the **Action button**: Glose reads your screen and you touch the sentence. Every expression
explained is kept in your lexicon.

A *glose* is the explanation of a difficult word. The interface is in French, for a French speaker
who reads in other languages, English first.

> [!NOTE]
> Glose is at its beginning: iPhone only, iOS 26 or later, on TestFlight for its author. No App Store build yet.

## ✨ What it does

**The panel**
- ⚡ **Translation at once**: Apple's Translation answers instantly when the passage's language and French are installed on the iPhone, free and offline. The Settings offer the download of English and French when they are missing.
- 🎯 **Then in context**: a fast model gives the translation as a French colleague would say it, and replaces Apple's.
- 🗣️ **Tone**: one sentence on the register and the intent (friendly, pressing, ironic…) and what is expected of you.
- 🧩 **Expressions**: the idioms, phrasal verbs, jargon and acronyms of the passage, each with what it means there.
- 📋 **Copier** copies the translation, 🔊 **Écouter** says the passage out loud in its language.

**From a screen**
- 🖼️ **An image**: share a screenshot or a photo to Glose. Its text is read on the iPhone (Apple's Vision), each passage is boxed, you touch the one to explain, or **Tout l'écran**.
- 🔘 **The Action button**: the action **Expliquer l'écran** takes a capture from a shortcut ("Prendre une capture d'écran", then "Expliquer l'écran") and opens Glose on it. The same shortcut works from a tap on the back or the Control Center. The app tells how to set it up.

**The lexicon**
- 🔖 **Everything is kept**: each expression explained joins the lexicon, with the passage it was met in. Search it, remove an entry with a swipe.
- ☁️ **A file of yours**: `lexique.md` in the **Glose** folder of iCloud Drive, in Markdown, that you or your assistant can read and edit. Without iCloud Drive it stays on the iPhone.

**The app**
- 🏠 **Accueil**: what Glose does and how to call it, a sentence to try it on, the lexicon, and the way to the settings. What isn't built yet is marked *Bientôt*.

**Your text, your choice**
- 🧠 **Your model**: the provider's list, with the few recommended for Glose first (the best ones under a dollar for a thousand explanations) and what each costs.
- 🔑 **Your provider**: OpenRouter by default, with your key, kept in the Keychain. Any address that speaks OpenAI's chat completions works too (Ollama on a home server, with or without a key).
- 📴 **Without network**, the iPhone's own model (Apple Intelligence) explains instead, when the iPhone has it.
- 🔒 **Textes pro en local**: the provider is never called, and what is explained is kept on the iPhone, not on iCloud Drive. Nothing leaves the iPhone.

**Coming next**, in order: the lexicon's daily review · the starter pack · the context glossary on iCloud Drive.

## 🧭 How it works

One engine (`GloseCore`), shared by the app and the share extension. Apple translates and the
explainer explains side by side; the panel shows each answer as it comes.

```
 any app                      Glose                                   
┌──────────────┐   share   ┌──────────────────────────────────────┐
│ a sentence   │ ────────▶ │ Apple Translation ──▶ translation    │  at once, on the iPhone
│ in any       │           │                                      │
│ language     │           │                                      │
└──────────────┘           │ explainer ──▶ translation in context │  1 to 3 s
                           │               tone · expressions     │
                           └──────────────────────────────────────┘
                              │ provider (OpenRouter, or yours)
                              │ or the iPhone's own model: offline, local only
```

## 🚀 Install

On a Mac with Xcode 26 and [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```sh
cd apps/ios && xcodegen generate && open Glose.xcodeproj
```

Run **Glose** on your iPhone, paste your [OpenRouter key](https://openrouter.ai/keys) in the app, then
touch **Essayer sur une phrase**. From then on: select a text in any app, **Partager → Glose**.

The App Group `group.com.mathieuletyrant.glose` and the iCloud container `iCloud.com.mathieuletyrant.glose`
must exist in the developer account (Xcode's automatic signing creates them). Apple's translation and Apple's model answer on a real iPhone only, not on the
simulator.

<details>
<summary>All settings</summary>

The app is its home and its Settings screen.

| Setting | | Default |
|---|---|---|
| Traduction | **Auto**: Apple at once, then the model refines. **Apple**: Apple alone, no explanation. **LLM**: waits for the model | Auto |
| Clé d'API | The provider's key. Needed for OpenRouter, optional elsewhere | |
| Modèle | Chosen in the provider's list: the recommended ones first, each with what a thousand explanations cost. Any other id can be typed | `google/gemini-3.5-flash-lite` |
| Adresse | The provider's address, up to its `/v1` | `https://openrouter.ai/api/v1` |
| Ce mois-ci | What the key spent this month, in dollars, as OpenRouter counts it (OpenRouter only: it is the one that says) | |
| Langue | The explanations' language: Français, or Anglais simple | Français |
| Textes pro en local | The provider is never called; the iPhone's own model explains, and the panel says so when it is missing. What is explained is kept on the iPhone alone | off |

</details>

## 🛠️ Develop

```sh
pnpm check    # SwiftFormat and SwiftLint, pinned in apps/ios/tools.env (static binaries, Linux or Mac)
pnpm test     # GloseCore's tests: the engine on recorded answers, no network (any Swift 6.2 toolchain)
pnpm format   # applies SwiftFormat
```

A build goes to TestFlight from the `testflight` workflow: at each merge to `main` that touches the app, by hand, or
by the `testflight` label on a pull request. It needs the `ASC_KEY_P8` secret (an App Store Connect API key) and the app's record in App Store Connect.

| Path | |
|---|---|
| `apps/ios/GloseCore` | The engine, a Swift package: builds and tests on Linux |
| `apps/ios/Shared` | The panel and the capture to touch, compiled into the app and each extension |
| `apps/ios/Glose` | The app: the home, the lexicon, the Settings screen and the action "Expliquer l'écran" |
| `apps/ios/GloseShare` | The share extension: "Partager → Glose" on a text or an image |
| `apps/ios/GloseTests` | The app's tests and the screenshots the CI posts on each PR |

The Xcode project is generated from [`apps/ios/project.yml`](apps/ios/project.yml) and not committed.
The CI lints and tests on Linux, then builds the app on macOS with warnings as errors, runs its tests
on a simulator and posts the screens' screenshots on the PR, in light and in dark.

📖 More: [the words](GLOSSARY.md) · [rules for coding agents](AGENTS.md)

## 📄 License

[Apache 2.0](LICENSE). The **Glose** name and logo aren't covered by it ([TRADEMARKS.md](TRADEMARKS.md)):
a fork you ship to others needs its own name, logo and bundle id.
