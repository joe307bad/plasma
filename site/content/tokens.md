---
title: Tokens
description: Every colour, text style, spacing and symbol a screen can use, and what each becomes on screen.
---

Tokens are names, not numbers. Because no view takes an RGB value, a point size or a distance, every screen follows Dark Mode, increased contrast, the person's accent colour and their chosen text size.

## Colours

`plasma.Color`, by meaning:

| Token | Use it for | Drawn as |
|---|---|---|
| `.Label` | Ordinary text | the system's label colour |
| `.Secondary` | Notes and less important text | the secondary label colour |
| `.Accent` | What can be pressed or chosen | the person's accent colour |
| `.Good` | Passed, healthy, done | system green |
| `.Caution` | Needs attention | system orange |
| `.Bad` | Failed or broken | system red |
| `.Pending` | Hasn't happened yet, between good and bad | system yellow |

Each adapts to light and dark appearance and to increased contrast. As text, each is darker or lighter than Apple's own where that would be hard to read: see [For everyone](/everyone/). Never let a colour be the only way to tell two things apart: the audit asks dots and meters for words too.

## Text styles

`plasma.TextStyle`, by role. Each follows Dynamic Type on an iPhone and the system's sizes on a Mac:

| Token | Use it for |
|---|---|
| `.LargeTitle` | A single large figure, such as a count |
| `.Title`, `.Title2`, `.Title3` | Headings, from largest to smallest |
| `.Headline` | The name of a thing in a list or group |
| `.Body` | Ordinary text |
| `.Callout` | Notes beside other content |
| `.Footnote` | Small print |
| `.Caption` | Labels under pictures and figures |

## Spacing

`plasma.Space`, on Apple's 4-point rhythm:

| Token | Points |
|---|---|
| `.Tight` | 4 |
| `.Snug` | 8 |
| `.Regular` | 12 |
| `.Wide` | 20 |

`Space.points()` returns the number, for renderers and tests.

## Symbols

`plasma.Symbol` is a fixed list of SF Symbols, so a misspelt name doesn't compile. `Symbol.name()` returns the SF Symbols name each one draws:

| Token | SF Symbol |
|---|---|
| `.Play` | `play.fill` |
| `.Refresh` | `arrow.clockwise` |
| `.Trash` | `trash` |
| `.Seal` | `checkmark.seal` |
| `.SealFill` | `checkmark.seal.fill` |
| `.Warning` | `exclamationmark.triangle.fill` |
| `.Failed` | `xmark.octagon.fill` |
| `.Speedometer` | `speedometer` |
| `.List` | `list.bullet` |
| `.Desktop` | `desktopcomputer` |
| `.Clock` | `clock` |
| `.Container` | `shippingbox` |
| `.Cube` | `cube` |
| `.Server` | `server.rack` |
| `.Check` | `checkmark.circle.fill` |
| `.Cycle` | `arrow.triangle.2.circlepath` |
| `.Drop` | `drop.fill` |
| `.Leaf` | `leaf.fill` |
| `.Circle` | `circle` |
| `.Dashed` | `circle.dashed` |
| `.Forward` | `chevron.forward` |
| `.Back` | `chevron.backward` |
| `.Ticket` | `ticket` |
| `.Checklist` | `checklist` |
| `.People` | `person.2` |
| `.Stethoscope` | `stethoscope` |
| `.Up` | `chevron.up` |
| `.Down` | `chevron.down` |
| `.Dot` | `circle.fill` |
| `.Info` | `info.circle` |
| `.Document` | `doc.text` |
| `.Link` | `link` |
| `.Wrench` | `wrench.and.screwdriver` |
| `.Results` | `chart.bar.doc.horizontal` |
| `.Plus` | `plus` |
| `.Gear` | `gearshape` |
| `.Photo` | `photo` |
| `.Chart` | `chart.bar` |
| `.Hourglass` | `hourglass` |

A symbol that isn't here can be added to the enum and to `Symbol.name` in `core/tokens.blood`, in the same pull request as the screen that needs it.
