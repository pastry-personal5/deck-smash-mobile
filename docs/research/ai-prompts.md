# AI prompt buttons

Status: Done

A button on a card that opens an AI app on the phone with a prompt about that card's word. Requested by the owner and researched 2026-12-25. The ChatGPT and Claude links [work on the owner's iPhone](#tested-on-an-iphone).

## The feature

1. Deck Smash reads a list of prompt templates with slots for the word or selection. Each template belongs to one AI app.
2. On the answer, the user opens the [Ask AI](../ux-design.md#ask-ai) menu and picks a template.
3. Deck Smash puts the word into the template and opens that template's AI app with the prompt.

Example template: `Explain "{word}" in simple English and give three example sentences.`

## Decision

**Open the AI app through a link with the prompt filled in. The user taps Send there.** The owner chose this on 2026-12-25.

A link cannot send the prompt by itself. Apple's Shortcuts app might, but it needs more setup and is not planned.

**Each template is a pair: one AI app and one prompt text.** The same task can have several templates, one for each app. For example, "Explain" can have one text for Claude and another for ChatGPT. The owner decided this on 2026-12-25.

**ChatGPT is the only AI app for now,** decided by the owner on 2026-12-26. A prompt can hold the card's word and the text selected on the card. The templates are files in [`assets/templates`](../../assets/templates/README.md), one folder for each AI app. They are not in the code, and the app has no form to write them. This replaces the list kept by the user, described above, and its sync. The details are in the [plan of P1-M15](../phase-1/milestone-15-ask-ai-overview.md).

Ask AI in Settings holds the word-field choice. The app list proposed by the owner can be revisited when a second AI app is supported.

## Opening with a link

| App | Link | Evidence | Sends by itself? |
|---|---|---|---|
| ChatGPT | `https://chatgpt.com/?q=…` | Not documented by OpenAI. [Reported working](https://dev.to/davidgomezdev/how-to-open-chatgpt-claude-gemini-perplexity-and-mistral-with-a-prompt-from-a-link-tested-5db) on iOS in November 2026 | No, when signed in |
| Claude | `https://claude.ai/new?q=…` | Not documented for phones. Reported working in the same test | No |
| Claude Code | `https://claude.ai/code/new?q=…` | [Documented](https://code.claude.com/docs/en/mobile.md) by Anthropic | No: "ready to review and send" |

- Both companies list these addresses as ones their iPhone apps open. We checked their published link files.
- If the app is not installed, the link opens in the browser.
- **Claude Code is made for coding work.** It needs a plan that includes it. For questions about a word, the normal Claude chat fits better.

## Gemini and Muse

Researched on 2026-12-26, because the owner asked. Nothing was tried on an iPhone.

| | ChatGPT | Gemini | Muse, by Meta |
|---|---|---|---|
| Link with a prompt | Works | None found that works | None found |
| Chat links that open the iPhone app, by the company's own list | `chatgpt.com/` with `q` or `prompt` | `gemini.google.com/chat`, no prompt named | `muse.ai/chat`, no prompt named |

- **Gemini:** [one tester](https://dev.to/davidgomezdev/how-to-open-chatgpt-claude-gemini-perplexity-and-mistral-with-a-prompt-from-a-link-tested-5db) found no reliable link with a prompt in November 2026. In a [post on Google's forum](https://discuss.ai.google.dev/t/opening-gemini-from-a-link-or-button-with-a-prompt-what-works-today/204335), the same person says that a link did not carry a prompt over on iPhone or Android, and that Google documents none. Browser extensions that add one do not help on an iPhone.
- **Muse** is Meta's personal agent at [muse.ai](https://muse.ai), apart from the Meta AI app. We found no page about links with a prompt. Third-party guides disagree about the countries where it is offered.
- **Muse acts on the user's behalf,** by Meta's description. Text from a stranger's deck is a greater risk there than in a chat.
- **What might work for both:** copy the prompt, open the app, and let the user paste it. For Gemini, use `/chat`. The usual advice is `/app`, but the iPhone app's list does not have that address on its own, so it probably opens the browser.

The lists are the `apple-app-site-association` files of each site, read on the same day. They say which addresses an app takes, not what it does with them.

## Not chosen: sending automatically with Shortcuts

Deck Smash can [run a shortcut by name](https://support.apple.com/guide/shortcuts/run-a-shortcut-from-a-url-apd624386f42/ios) and pass it the prompt. The shortcut then uses the AI app's own action.

- **Claude** has an [Ask Claude action](https://support.claude.com/en/articles/10263469-use-claude-app-intents-shortcuts-and-widgets-on-ios), which can answer without opening the Claude app.
- **ChatGPT** has an [Ask ChatGPT action](https://9to5mac.com/2024/05/23/apple-shortcuts-and-chatgpt-for-mac/). We found no current OpenAI page describing it.
- **Claude Code:** we found no such action.

Drawbacks: the user must create each shortcut by hand, the Shortcuts app appears in between, and the answer may not open as a chat for follow-up questions.

## Design notes

- **Which field is the word?** ai-anki-deck-creator decks have a `Headword` field. For other decks, use the first field and let the user change it once per note type.
- **Clean the word.** Remove HTML and `[sound:…]` tags, and use the answer text of cloze deletions.
- **Limit the length.** Deck Smash uses 4,000 characters after encoding, the longest working length in the [P1-M15 probe](#p1-m15-probe).
- **Decks are untrusted.** Text from a stranger's deck ends up in the prompt. Reviewing it before sending protects the user.
- **Copy long prompts.** Deck Smash copies prompts that exceed its link limit and shows how to paste them in ChatGPT.
- **Privacy.** Choosing a template hands its filled prompt to ChatGPT or the browser. The user sends the draft from there.
- **Sync.** The word-field choice is shared. Each installation carries its own templates.

## Tested on an iPhone

Tested on the owner's iPhone on 2026-12-26 with a throwaway app, with both AI apps installed and signed in:

- **The ChatGPT and Claude links opened their apps**, not the browser. The app allowed only installed apps to take the link, with `universalLinksOnly`.
- **The whole prompt arrived, unsent.** It had three lines with Korean text, both kinds of quotes, `&`, `+`, `=` and `%`. Everything except letters and digits was percent-encoded.
- **Coming back showed the same card and side.** iOS had not closed the app in between.

Not tested: the Claude Code link, long prompts, and a phone without the AI app.

## P1-M15 probe

The owner tested links from SwiftUI's `openURL` on the iPhone. The 4,000-character prompt worked and the 8,000-character prompt failed. The probe counted the encoded prompt, including Korean, quotes, line breaks and query punctuation.

The probe passed all four URLs to iOS and became active again after each attempt. At 8,000 characters, iOS still reported accepting the URL. The owner checked whether the draft arrived.

The owner selected `첫째` by touch. The selection handles appeared while the live readout stayed empty. Tapping Ask AI and then Read Selection returned `첫째` in the menu item's action.

## Claude Code's warning on filled-in prompts

Reported by the owner on 2026-12-26. Claude Code shows this with a prompt that was filled in for the user:

> Use caution before sending. Malicious content could trick Claude into harmful actions or sharing your data.

- **Likely cause, not confirmed:** the prompt came from a link, so Claude cannot know who wrote it.
- **Deck Smash cannot hide it,** because it is on Claude's own screen. Anthropic's [page about these links](https://code.claude.com/docs/en/mobile.md), checked the same day, mentions neither the warning nor a way to turn it off.
- **It fits our case.** Text from a stranger's deck ends up in the prompt, so read it before tapping Send.
- **Not known:** which link and device showed it, and whether the normal Claude link shows it too. Our own test did not record a warning there. Pasting a copied prompt might avoid it, but that is untested.
