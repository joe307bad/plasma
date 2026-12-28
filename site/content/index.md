---
title: Plasma
description: Native Mac and iPhone apps written only in Blood, drawn with Apple's own controls, with Apple's guidelines enforced by the compiler.
---

# Native Mac and iPhone apps, written in Blood

Plasma is a [Blood](https://github.com/anomalyco/blood) package for writing apps for macOS 26 and iOS 26. You describe each screen as plain data: a title, a sidebar, a toolbar, groups, tables, fields and buttons. Plasma draws that description with AppKit's own controls on a Mac and UIKit's on an iPhone.

![The Plasma Tour on a Mac: a table of tasks with coloured dots](shot:tour-table)
![The Plasma Tour on an iPhone: the same table of tasks](shot:tour-iphone-table)

One description of the screen, drawn by AppKit on the left and UIKit on the right.

Because the controls are Apple's, an app gets Liquid Glass, Dark Mode, Dynamic Type, VoiceOver and full keyboard use without asking for them. There is no Swift, Objective-C or C to write, and no bindings to generate: Blood calls Apple's frameworks directly.

> **Status: early.** Plasma runs real apps, including [Garden](https://github.com/joe307bad/blood/tree/main/garden) on the Mac and on TestFlight. Blood is pre-alpha, though, and Plasma's API can change between commits. Pin the commit you build against.

## What makes it different

- **Guidelines are types.** A button with only an icon, a colour given in RGB, a font size in points or a screen with two main actions doesn't compile. [Guidelines](/guidelines/) lists every rule and when it is checked.
- **One description, two systems.** A screen is a value of type `plasma.Screen`. `plasma.mac` draws it with a sidebar beside the content; `plasma.phone` draws it as a navigation stack with a tab bar.
- **Screens are data.** An app's whole interface can be tested with `blood test`, on Linux, with no simulator and no window.
- **Small and fast.** A Plasma app opens to a window faster than TextEdit and uses less memory. See [Measuring apps](/measuring/).

## A whole app

An app is a model, a function that draws it, and a function that changes it:

```blood
pub fn draw(m: Model) -> plasma.Screen {
    let add = plasma.Button.icon(.Play, "Add One", plasma.Msg { kind: ADD })
    let s = plasma.Screen.new("Counter", plasma.Primary.action(add))
    s.body.push(.Group { title: "Count", items: [
        plasma.text("${m.count}", .LargeTitle)
        .Meter { label: "Towards ten", value: m.count.to_f64(), most: 10.0, reads: "${m.count} of 10", color: .Accent }
    ] })
    s
}

pub fn on(mut m: Model, msg: plasma.Msg) {
    if msg.kind == ADD { m.count += 1 }
}
```

[Your first app](/first-app/) builds and runs this on a Mac in a few minutes.

## Where to go next

| If you want to | Read |
|---|---|
| Set up Blood and add Plasma to a project | [Install](/install/) |
| Build a Mac app from nothing | [Your first app](/first-app/) |
| Understand models, messages and drawing | [How Plasma works](/concepts/) |
| Know everything a screen can hold | [Screens](/screens/) and [Views](/views/) |
| Ship to TestFlight | [Shipping an app](/shipping/) |
| Look something up | [API reference](/reference/) and [Tokens](/tokens/) |

## Packages

| Package | Folder | Job |
|---|---|---|
| `plasma` | `core/` | Describes a screen, its tokens and the audit. No capabilities and no FFI, so it runs anywhere |
| `plasma.mac` | `mac/` | Draws a screen on macOS 26 with AppKit |
| `plasma.phone` | `phone/` | Draws a screen on iOS 26 with UIKit |
| `plasma.window` | `window/` | `plasma-window`, which times how long any Mac app takes to show a window |
| `plasma.probe` | `probe/` | A minimal AppKit program, for finding out what the runtime allows |
| `tour`, `tour.mac` | `examples/tour/` | The example app shown on these pages |
