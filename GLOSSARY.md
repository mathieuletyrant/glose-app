# Glossary

The words Glose's code, docs and reviews use for its moving parts. One name per thing. A word under _Avoid_ names the
same thing and shouldn't be used for it. The interface is in French: its word for a term is given when it shows one.

**Passage**. The text to explain, in any language but the reader's: a word, a sentence, a message. What the user
shares or touches.
_Avoid_: text, input, selection, source

**Gloss** (`Gloss`). What Glose gives for a passage: its translation in context, its tone, and its expressions. One
answer of an explainer.
_Avoid_: result, explanation (that is the tone and the expressions, without the translation), response

**Quick translation** (`GlossStep.quickTranslation`). Apple's translation of the passage, shown at once and replaced
by the gloss's when it comes. Word for word at times: it knows no context.

**Tone** (`Gloss.tone`, "Ton"). One sentence on the passage's register and intent. None for a word or a neutral
sentence.

**Expression** (`Expression`, "Expressions"). An idiom, a phrasal verb, a piece of jargon or an acronym of the
passage, with what it means there: its term as written, and its meaning.
_Avoid_: word, term (that is the expression's text), entry

**Engine** (`GlossEngine`). Glosses a passage: it runs the translator and the explainers the settings ask for, and
tells the panel each step in order.

**Step** (`GlossStep`). What the engine tells while it works: a quick translation or why there is none, the gloss, or
a failure.

**Translator** (`Translator`, `AppleTranslator`). Gives the quick translation: Apple's Translation framework, on the
iPhone, when the passage's language and French are installed.

**Detector** (`LanguageDetector`, `AppleLanguageDetector`). Says what language a passage is written in. The
translator translates from it, and the panel reads the passage out loud in it.

**Reader's language** (`PassageLanguage.reader`). French: what a passage is translated into. A passage already in it
has no quick translation.

**Explainer** (`Explainer`). Makes a gloss with a language model. Two exist: the **provider's**
(`ProviderExplainer`), and **the iPhone's own** (`LocalExplainer`, Apple's Foundation Models), which is the fallback
without network and the only one with local only.
_Avoid_: LLM (the interface's word for the Auto / Apple / LLM choice only), AI, model (that is what a provider runs)

**Provider** (`Provider`, "Fournisseur"). Where the provider's explainer calls its model: OpenRouter by default, or
any address that speaks OpenAI's chat completions (Ollama on a home server). An address, a model and, for OpenRouter,
an API key.
_Avoid_: backend, server, API

**Model** (`ProviderModel`, `ModelList`, "Modèle"). What a provider runs to make a gloss, chosen in the provider's
list. A **recommended** one is among the best whose thousand glosses cost a dollar at most.

**Translation mode** (`TranslationMode`, "Traduction"). Who translates: Auto (the translator at once, then an
explainer), Apple (the translator alone, no explanation), LLM (an explainer alone).

**Local only** (`GloseSettings.localOnly`, "Textes pro en local"). The provider is never called: nothing leaves the
iPhone.

**Failure** (`GlossFailure`). Why a passage got no gloss or no translation: offline, a refused key, an answer that
can't be read, no translator, no explainer, local only without the iPhone's own model. The panel says each with what to do about it.

**Panel** (`GlossPanel`, `PanelState`). The sheet that shows a passage's gloss over the app it comes from: the
translation at once, the tone and the expressions when they come.
_Avoid_: sheet, popup, result screen

**Home** (`HomeView`, "Accueil"). The app's first screen: what Glose does and how to call it, a passage to try, and
the way to the settings.

**Settings** (`GloseSettings`, `SettingsStore`, "Réglages"). The translation mode, the provider, the explanations'
language and local only, shared by the app and its extensions through the App Group. The API key is not a setting: it
is a secret (`SecretStore`, the Keychain).

**Spending** (`Spending`, "Ce mois-ci"). What the API key spent this month, in dollars, asked from the provider when
it says (OpenRouter does): the key's own count, whatever used the key.

**Share extension** (`GloseShare`). "Partager > Glose" on a text or an image, in any app: the first way in. Apps share a text in
more than one shape (a string, bytes, a file, a styled text): `SharedPassage` reads the passage out of each.

## Named, not built yet

These words are taken by the spec; nothing in the code carries them so far.

**Lexicon** ("Lexique", `Glose/lexique.md`). The expressions kept to be learned, each with the passage it came from.
**Review** ("Révision"). The daily questions on the lexicon's expressions, spaced by how well each is known.
**Context glossary** ("Glossaire", `Glose/glossaire.md`). The proper nouns and the job's vocabulary the explainer is
told about, when one appears in the passage.
**Screen reading**. The Action button's way in: the screen is captured, its text read on the iPhone, and the line
touched becomes the passage.

**Capture** (`Capture`, `CaptureView`). An image of a screen, or a photo, whose text is read on the iPhone. Its
**lines** (`ScreenLine`) are what the **text recognizer** (`TextRecognizer`, Apple's Vision) reads; a sentence that
wraps over several lines is one passage, boxed on the capture, to touch. "Tout l'écran" is all of them.
_Avoid_: screenshot (a capture may be a photo), OCR

**Action** (`ExplainScreenIntent`, "Expliquer l'écran"). What a shortcut gives a capture to, from the Action button,
a tap on the back or the Control Center: Glose opens on the capture.

**Lexicon** (`Lexicon`, `LexiconStore`, "Lexique"). The expressions Glose explained, each an **entry**
(`LexiconEntry`) with its meaning, the passage it was met in (its **context**) and the day it was kept. A Markdown
file, `lexique.md`, in the Glose folder of iCloud Drive; what was glossed with local only is kept in a second file,
on the iPhone alone.
_Avoid_: history, vocabulary, saved words
