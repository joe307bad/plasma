# Everybody can use a Plasma app

What was missing was found by using the tour as these people do: through VoiceOver's own tree, in pictures of each look, and in Arabic.

- **VoiceOver.** Symbols that only decorate were said, and so were nameless buttons over a table's lines. Both are silent now, and titles are headings. What VoiceOver pressed, chose or scrolled on a Mac did nothing until the next event, such as the pointer's: the event loop is woken for it (`plasma_idle`).
- **Contrast.** Apple's secondary colour is 3.9 to 1 on a card, and its blue 3.5. `plasma.ink` makes a text's colour darker or lighter until it is 4.5, or 7 with more contrast asked for. Symbols keep their colours.
- **Languages.** A screen has a `Language`: a table of an app's words and Plasma's own. The audit says which of Plasma's are missing.
- **Right to left.** A Mac's tables, which are placed by hand, turn round, and so does what slides sideways on an iPhone. All else was AppKit's and UIKit's already.
- **Every app** that depends on Plasma has to allow three more callbacks: `plasma_idle`, `plasma_ink` and `plasma_phone_ink`.

Proved by `.garden/tests/everyone-mac.robot` and `everyone-iphone.robot`. A Mac's own settings aren't touched: the tour is told inside its process that more contrast is on. The iPhone is a simulated one that XCUITest taps.

While somebody records a window, AppKit lays a badge over it: a window of its own in the app, `NSLocalWindowSharingWindow`, called "Window", and first in the list that VoiceOver gets. An app of AppKit alone gets it too, so it isn't Plasma's. Garden records, so the Mac tests leave out that one class of window and nothing else.
