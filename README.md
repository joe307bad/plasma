# Plasma

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Blood 0.0.23](https://img.shields.io/badge/Blood-0.0.23-8a2be2.svg)](https://github.com/anomalyco/blood)

**Native Mac and iPhone apps from one description of a screen, with Apple's Human Interface Guidelines enforced by the compiler.**

Plasma is a [Blood](https://github.com/anomalyco/blood) package. You describe each screen as plain data: a title, a sidebar, a toolbar, groups, tables, fields and buttons. Plasma draws it with AppKit's own controls on macOS 26 and UIKit's on iOS 26, so Liquid Glass, Dark Mode, Dynamic Type, VoiceOver and keyboard use come with it. There is no Swift, Objective-C or C to write, and no bindings to generate.

A guideline that can be checked while compiling is a compile error: a button with only an icon, an RGB colour, a font size in points, or a screen with two main actions doesn't build.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/shots/tour-table-dark.png">
    <img src="docs/shots/tour-table.png" width="72%" alt="The Plasma Tour on a Mac: a table of tasks with coloured dots">
  </picture>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/shots/tour-iphone-table-dark.png">
    <img src="docs/shots/tour-iphone-table.png" width="23%" alt="The same table on an iPhone">
  </picture>
</p>
<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/shots/tour-settings-dark.png">
    <img src="docs/shots/tour-settings.png" width="72%" alt="The Plasma Tour's Settings on a Mac: switches, a stepper and a slider">
  </picture>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/shots/tour-iphone-settings-dark.png">
    <img src="docs/shots/tour-iphone-settings.png" width="23%" alt="The same Settings on an iPhone">
  </picture>
</p>

**Documentation: [plasma.joebad.com](https://plasma.joebad.com)**

> **Status: early.** Plasma works and runs real apps, but Blood is pre-alpha and Plasma's API may change between commits. Pin a commit, as below.

## Contents

- [Why Plasma](#why-plasma)
- [Requirements](#requirements)
- [Getting started](#getting-started)
- [A screen in Plasma](#a-screen-in-plasma)
- [What the compiler refuses](#what-the-compiler-refuses)
- [Packages](#packages)
- [Testing](#testing)
- [Performance](#performance)
- [Project status](#project-status)
- [Contributing](#contributing)
- [License](#license)

## Why Plasma

- **Apple's controls, not look-alikes.** Every button, sidebar, toolbar and table is the system's own, so the app keeps up with each new macOS and iOS without being redrawn.
- **One description, two systems.** A screen is a value of type `plasma.Screen`. `plasma.mac` and `plasma.phone` each draw it the way their platform expects: a sidebar beside the content on a Mac and an iPad, a navigation stack on an iPhone.
- **Guidelines you can't forget.** Semantic colours, text styles, spacing tokens, labelled images and one primary action per screen are in the types. What depends on layout or real text is checked by an audit that runs in `blood test`.
- **Small and fast.** No runtime beyond Blood's. An app built with it opens faster than TextEdit and uses less memory ([Performance](#performance)).
- **Testable anywhere.** Screens are data, so an app's whole interface can be tested on Linux, without a simulator.

## Requirements

| To | You need |
|---|---|
| Write screens and run their tests | [Blood 0.0.23](https://github.com/anomalyco/blood/releases/tag/v0.0.23), on macOS or Linux |
| Build and run a Mac app | A Mac with Apple silicon and macOS 26 |
| Build an iPhone app, bundle or sign anything | Xcode 26 with the iOS 26 SDK |

## Getting started

### Try the tour

```sh
git clone https://github.com/joe307bad/plasma && cd plasma
blood test examples/tour/core              # every screen passes the audit
blood build tour.mac.main -o target/tour-mac
target/tour-mac                            # or: target/tour-mac --show table
```

The same tour on an iPhone simulator, with Xcode 26:

```sh
sh phone/bundle.sh tour.phone tour_main "Plasma Tour" com.joebad.plasmatour 1.0 1 sim target/phone examples/tour/icon.png examples/tour/pictures/lake.jpg examples/tour/pictures/moves.gif examples/tour/icon.png
sh phone/photograph.sh "target/phone/Plasma Tour.app" com.joebad.plasmatour target/shots table=table
```

### Add Plasma to your project

Plasma is an ordinary Blood package, fetched from this repository at a release tag. Your app's own package depends on `plasma` alone, with no `allow_ffi` and no capabilities, so it can only describe screens:

```blood
Package {
    name: "myapp"
    src: "."
    caps: []
    deps: [Dep { name: "plasma", source: .Git { url: "https://github.com/joe307bad/plasma.git", tag: "v0.0.13", path: "core" } }]
}
```

The package with `main` adds the renderer. It reaches AppKit, so it needs `allow_ffi`, and AppKit calls back into it, so it names those callbacks:

```blood
Package {
    name: "myapp.mac"
    src: "."
    entry: "myapp.mac.main"
    caps: []
    deps: [
        Dep { name: "myapp" }
        Dep { name: "plasma", source: .Git { url: "https://github.com/joe307bad/plasma.git", tag: "v0.0.13", path: "core" } }
        Dep { name: "plasma.mac", allow_ffi: true, allow_callbacks: ["plasma_dragged", "plasma_draw", "plasma_dropped", "plasma_idle", "plasma_ink", "plasma_links", "plasma_list_cell", "plasma_list_count", "plasma_pasted", "plasma_point", "plasma_row_count", "plasma_row_view", "plasma_tint", "plasma_tool_item", "plasma_tool_names", "plasma_yes"], source: .Git { url: "https://github.com/joe307bad/plasma.git", tag: "v0.0.13", path: "mac" } }
    ]
}
```

`blood pkg lock` records the commit and a hash of what it fetched. For an iPhone, depend on `plasma.phone` the same way, with `path: "phone"` and `allow_callbacks: ["plasma_phone_answer", "plasma_phone_awake", "plasma_phone_close", "plasma_phone_copied", "plasma_phone_documents", "plasma_phone_drag", "plasma_phone_draw", "plasma_phone_drop", "plasma_phone_frame", "plasma_phone_ink", "plasma_phone_less", "plasma_phone_list_cell", "plasma_phone_list_chosen", "plasma_phone_list_count", "plasma_phone_list_head", "plasma_phone_list_parts", "plasma_phone_list_search", "plasma_phone_list_title", "plasma_phone_more", "plasma_phone_photos", "plasma_phone_picked", "plasma_phone_ready", "plasma_phone_rest", "plasma_phone_row", "plasma_phone_rows", "plasma_phone_tab", "plasma_phone_tint", "plasma_phone_yes"]`. [Install](https://plasma.joebad.com/install/) has the details.

## A screen in Plasma

An app is a model, a function that draws it, and a function that changes it. This is the tour's counter ([`examples/tour`](examples/tour)), shortened:

```blood
pub fn draw(m: Model) -> plasma.Screen {
    // A screen decides on its one main action, or says it has none. Forgetting is a compile error.
    let s = plasma.Screen.new("Controls", plasma.Primary.action(plasma.Button.icon(.Play, "Add One", plasma.Msg { kind: ADD })))
    s.body.push(.Group { title: "Counter", items: [
        plasma.text("${m.count}", .LargeTitle)
        .Meter { label: "Towards ten", value: m.count.to_f64(), most: 10.0, reads: "${m.count} of 10", color: .Accent }
        .Press { button: plasma.Button.new("Reset", plasma.Msg { kind: RESET }).enabled_if(m.count > 0) }
    ] })
    s
}

pub fn on(mut m: Model, msg: plasma.Msg) {
    match msg.kind { ADD => m.count += 1, RESET => m.count = 0, _ => {} }
}
```

On a Mac, `plasma.mac.run` opens the window and calls `on` and `draw` as things happen:

```blood
pub fn main() {
    provide { std.sys.Host, plasma.mac.Kit } {
        plasma.mac.run<Model>("My App", Model {}, |m: Model| -> plasma.Screen { draw(m) }, |mut m: Model, move msg: plasma.Msg| { on(mut m, msg) })
    }
}
```

A screen can hold text and markdown, groups, rows and columns, buttons, fields and markdown editors, links, meters, steps, pictures, video, tables with coloured dots, long lists with a search, charts and other drawings of the app's own, progress, and pages in sections. Slow work a screen asks for runs on another thread, so the screen goes on answering. Around it: a sidebar with places, pull-down choices and a sort order, a toolbar with tabs, tools and the primary action, and Back and Forward.

## What the compiler refuses

Each program in [`refusals/`](refusals) breaks one rule and must not compile; [`control.blood`](refusals/control.blood) keeps every rule and must. `sh refusals/check.sh` checks all of them.

| Rule from Apple's guidelines | Refused program | How |
|---|---|---|
| Use system colours, so the app adapts to light, dark and high contrast | `color` | There is no RGB colour, only a semantic `Color` |
| Support Dynamic Type | `size` | No point sizes, only text styles |
| Use consistent spacing | `spacing` | Spacing takes tokens, not numbers |
| Images say what they mean | `unlabelled` | A picture needs what VoiceOver reads, or `.Decorative` |
| Icon-only buttons still have a name | `icon` | An icon button's constructor needs a title |
| Use SF Symbols that exist | `symbol` | Symbols are an enum, so a misspelling doesn't compile |
| Destructive actions ask first | `destructive` | A destructive button can't be built without a `Confirmation` |
| One clear primary action per screen | `two_primaries`, `no_primary` | A screen takes one linear `Primary`, used exactly once or given up with `none()` |
| Liquid Glass is for controls, not content | `glass` | Content has no glass to ask for |
| Standard controls only | `forged` | A button can only be made by its constructors |

Rules that depend on real text and layout run as an audit, `plasma.audit(screen)`, in your app's tests: short title-case button names without a full stop, at most a few toolbar buttons, two to five main views, every field, control, link, place and table column named, sliders and steppers inside their scales, dots and bars never told apart by colour alone, pictures that say what they show, and screens no deeper than six levels. On an iPhone, `phone/photograph.sh` also checks every screen at the smallest, usual and largest text sizes for clipped text, controls under 44 points and missing VoiceOver names.

## Packages

| Package | Folder | Job |
|---|---|---|
| `plasma` | [`core/`](core) | The description of a screen, its tokens, and the audit. No capabilities and no FFI; runs anywhere |
| `plasma.mac` | [`mac/`](mac) | Draws a screen on macOS 26 with AppKit |
| `plasma.phone` | [`phone/`](phone) | Draws a screen on iOS 26 with UIKit |
| `plasma.window` | [`window/`](window) | `plasma-window`: times from launch to a window on screen, for benchmarks |
| `plasma.probe` | [`probe/`](probe) | A minimal AppKit program, for finding out what the runtime allows |
| `tour`, `tour.mac`, `tour.phone` | [`examples/tour/`](examples/tour) | The example app, on a Mac and an iPhone |
| `site` | [`site/`](site) | The documentation site, built with [blood-web](https://github.com/anomalyco/blood-web) |

Scripts: [`mac/bundle.sh`](mac/bundle.sh) and [`phone/bundle.sh`](phone/bundle.sh) wrap a program in a signed app bundle, [`phone/photograph.sh`](phone/photograph.sh) photographs and audits an app in the iOS simulator, and [`tools/testflight.sh`](tools/testflight.sh) and [`mac/release.sh`](mac/release.sh) sign and upload.

## Testing

| Check | Command | Where |
|---|---|---|
| Unit tests and the audit of every tour screen | `blood test core` and `blood test examples/tour/core` | anywhere |
| Every rule refuses a program that breaks it | `sh refusals/check.sh` | anywhere |
| Use cases, on a real window | `robot .garden/tests` ([Robot Framework](https://robotframework.org)) | a Mac |
| Layout at every text size | `sh phone/photograph.sh APP ID OUT` | a Mac with Xcode 26 |
| Launch time and memory against Apple's apps | `checks` with [`.garden/garden.toml`](.garden/garden.toml) | a Mac |

CI runs the first two on Linux, when started by hand. `sh tools/release.sh --check` runs everything but the last on a Mac, and a release needs it to pass.

Plasma is the first project driven by [Garden](https://github.com/joe307bad/blood/tree/main/garden), its software factory. [`.garden/garden.toml`](.garden/garden.toml) lists what Plasma must do as scenarios and use cases. Garden reads it at a commit through GitHub's API, and keeps every Robot result, screenshot and video against the commit, and its message, that it tested. Each test in [`.garden/tests/`](.garden/tests) is tagged `case:plasma/SCENARIO/CASE` for the use case it proves.

## Performance

Medians on GitHub's macOS 26 runner, for an app built with Plasma against apps Apple ships:

| | Plasma app | TextEdit | Calculator | Activity Monitor |
|---|---|---|---|---|
| Launch to window | 590 ms | 724 ms | 1012 ms | 888 ms |
| Memory | 24.8 MB | 33.8 MB | 39.6 MB | 37.3 MB |

These apps do more than a small Plasma app does. The comparison shows that Plasma adds little, not that it makes a better editor. The figures were measured with Garden for Mac; [`.garden/garden.toml`](.garden/garden.toml) now measures the tour.

## Credits

The markdown editor is a port of [EasyMDE](https://github.com/ionaru/easy-markdown-editor) by Jeroen Akkerman, after SimpleMDE by Sparksuite, under the [MIT License](LICENSE-EasyMDE).

## Project status

Works today: the Mac, iPhone and iPad renderers, sidebar, toolbar, tabs, choices, tables, sections, forms with fields, editors, switches, menus and dates, sheets and alerts, a menu item for every control on a Mac, markdown, pictures and video, long lists, drawings, progress for slow work, the 13 compile-time rules and the run-time audit. Text is easy to read in light, dark and high contrast, and an app can be in [any language](https://plasma.joebad.com/everyone/), also from right to left. The scenarios in [`.garden/garden.toml`](.garden/garden.toml) are the roadmap.

Limits:

- Blood is pre-alpha and Apple's APIs change every year.
- Linking an app needs a Mac with Xcode 26. `plasma` itself, and type-checking everything, run anywhere.
- Passing these checks isn't the same as passing App Store review.

The full documentation is at [plasma.joebad.com](https://plasma.joebad.com), built from [`site/`](site).

## Contributing

Contributions are welcome. [CONTRIBUTING.md](CONTRIBUTING.md) covers setting up, the checks a change must pass, and how a new guideline rule or view is added.

## License

[MIT](LICENSE). The name: plasma is the clear, translucent part of blood, as Liquid Glass is the translucent layer of Apple's interface.
