---
title: For everyone
description: VoiceOver, contrast, other languages and writing from right to left, and what an app has to do for each.
---

## VoiceOver

The controls are Apple's, so VoiceOver knows each one. Plasma gives each its name, says a page's title and its groups' titles as headings, and keeps quiet about what only decorates. An app has nothing to add: a picture or an icon button without words doesn't compile, and the [audit](/guidelines/) reports any other control without a name.

## Text that can be read

Text stands out from what is behind it by at least 4.5 to 1, light and dark, and by 7 to 1 where somebody asked for more contrast. Apple's own secondary and accent colours don't always, so Plasma makes a text's colour darker or lighter until it does. A symbol, a dot or a bar keeps Apple's colour, as words always say the same.

## Another language

A screen has a `language`. An app looks its words up in it, and Plasma says its own words, such as Back, Cancel and the titles of a Mac's menus, in the same one:

```blood
const GERMAN: str = r#"
Save = Sichern
%1 of %2 left = Noch %1 von %2
Back = Zurück
"#

let t = plasma.Language.new("de", GERMAN)
let s = plasma.Screen.new(t.said("Tasks"), plasma.Primary.none())
s.subtitle = t.with("%1 of %2 left", "2", "3")
s.language = t.clone()
```

| Function | Returns |
|---|---|
| `Language.new(code, table)` | A language with a line for each text: `English = translation`. `\n` in a line is a new line |
| `Language.english()` | What a screen has when nothing else is said |
| `l.said(text)` | `text` in it, or as it was if the table has no line for it |
| `l.with(text, first, second)` | The same with `%1` and `%2` filled in, which each language may have elsewhere |
| `l.missing(words)` | Which of these it has no line for |
| `plasma.own_words()` | Every word that Plasma says itself |

The audit reports each of Plasma's own words that a screen's language has no line for, so a translation is whole before anybody sees it.

`plasma.mac.wanted_language()` and `plasma.phone.wanted_language()` say which language the person wants, among those that the app's bundle has. The bundle scripts take them from `PLASMA_LANGUAGES`:

```sh
PLASMA_LANGUAGES="de ar" sh mac/bundle.sh ...
```

A field is read by its name on the screen, so give `typed_in` the translated one.

## From right to left

Where the person's language runs from right to left and the app has it, everything turns round: the sidebar, tables, what begins at a line's start, and what slides sideways on an iPhone. An app does nothing for it. Drawings stay as the app drew them.

The [tour](https://github.com/joe307bad/plasma/tree/main/examples/tour) is in English and Arabic.
