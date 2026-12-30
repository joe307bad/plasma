---
title: How Plasma works
description: Models, messages and drawing; why screens are data; and how the description reaches AppKit and UIKit.
---

## Three parts

Every Plasma app has the same three parts:

| Part | Type | Job |
|---|---|---|
| The model | your own struct | Everything the app remembers |
| `draw` | `fn(Model) -> plasma.Screen` | Turns the model into what is shown, and does nothing else |
| `on` | `fn(mut Model, plasma.Msg)` | Changes the model when something happens |

There is no view state to keep in step with the model. After every message the renderer asks `draw` for the whole screen again and changes only the controls that differ.

## Messages

A `plasma.Msg` is two numbers: a `kind`, which says what happened, and an `arg`, which says to which item. Constants make them readable:

```blood
pub const GO: u32 = 1
pub const TOGGLE: u32 = 2

plasma.Msg { kind: TOGGLE, arg: 3 }   // the fourth task was pressed
```

Messages are values, so a test can send the same ones a person would. They are also what places, tabs, links, table cells, sections and buttons carry. A message from a place, a tab or a choice should only select something. Only a button acts.

## Screens are data

`draw` returns a `plasma.Screen`, an ordinary struct. Nothing is drawn while it is built, so:

- a test can call `draw` and look at the result, on any machine
- `plasma.audit` can check every screen an app can show
- an app can list every message that leads somewhere, and test all of them in a loop

The tour does exactly that:

```blood
test "every screen of the tour keeps Plasma's rules" {
    let m = Model {}
    for msg in everywhere() {
        on(mut m, msg)
        assert plasma.audit(draw(m)) == []
    }
}
```

## Capabilities

Blood says in each function's type which effects it needs. Plasma uses that to keep the system out of your screens:

- `plasma` has `caps: []` and no FFI. A package that depends only on it can't open files, reach the network or call AppKit.
- `plasma.mac` and `plasma.phone` need the `Kit` service, which reaches Apple's frameworks. Only the package with `main` provides it, with `provide { std.sys.Host, plasma.mac.Kit } { ... }`.

So the part of your app that has to be right, the model and its screens, is pure and testable, and the part that touches the system is a few lines.

## From a screen to AppKit

On a Mac, `plasma.mac.run` opens one window with a sidebar, a toolbar and a scrolling content area, and runs the event loop itself:

1. It draws the first screen.
2. It waits for an event, and turns presses, chosen rows, tabs and menu choices into messages.
3. It calls `on` with each message, then `draw`, and changes the window to match.
4. While a screen has a `follow` message, it sends that every two seconds, for things that change by themselves.

An iPhone works the other way round: UIKit owns the loop and calls the app. [iPhone and iPad](/iphone/) covers the callbacks.

## Tokens instead of numbers

Colours, text styles, spacing and symbols are enums, not numbers. `.Accent` follows the person's accent colour and contrast settings; `.Headline` follows their text size; `.Snug` is always eight points. [Tokens](/tokens/) lists them all.

## What Plasma doesn't do

Plasma draws standard controls only. There is no canvas, no custom view and no way to place something by coordinates. If an app needs something Plasma lacks, the answer is a new view in `plasma`, drawn by both renderers and covered by the audit. [CONTRIBUTING.md](https://github.com/joe307bad/plasma/blob/main/CONTRIBUTING.md) explains how to add one.
