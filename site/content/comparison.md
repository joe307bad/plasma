---
title: Compared with others
description: How Plasma differs from the other interface toolkits for Blood, with a matrix of what each one trades.
---

Blood has several ways to put an interface on screen. This page compares Plasma with the ones listed in [awesome-blood](https://github.com/hashgraph-online/awesome-blood) and the projects it links to, and with BloodKit, which isn't in that list. Each row comes from that project's own README in December 2026. Where a README doesn't say, the cell says so rather than guessing.

## The short version

- **Plasma** draws Apple's own controls, and only Apple's. It is the choice when an app should look and behave exactly like a Mac or iPhone app, and when you want Apple's guidelines checked by the compiler. It gives up Android, Windows, Linux, the browser and custom drawing to get there.
- Blood's [`ui`](https://github.com/anomalyco/blood/blob/dev/pkg/ui/README.md) draws its own controls on the GPU, everywhere: desktop, browser, Android and iOS. It is the choice for one look on every platform, and for canvas drawing and animation.
- [Blood Native](https://github.com/erkamyaman/blood-native) puts real iOS and Android views on screen through React Native's renderer, with Expo. It is the choice for phone apps on both systems, with hot reload, at the cost of React Native and Expo inside the app.
- [Oxy](https://github.com/mysbryce/oxy) makes desktop apps with either `ui`'s components or the system's web view. It is the choice for Windows today, or for an interface written in HTML.
- [SerumUI](https://github.com/rishabhx29/serumui) is a set of components for `ui`, copied into your project. It sits on top of `ui` rather than beside it.
- [Batatui](https://github.com/orhun/batatui) draws in the terminal, as a port of Ratatui.
- [BloodKit](https://github.com/rastreus/bloodkit) draws everything itself with Metal: scenes, particles, and glass panels and game HUDs over them. It is the choice for generative visuals or a game's readouts on a Mac, and a demo with a reusable kit inside rather than a set of controls.

## The matrix

| | Plasma | Blood `ui` | Blood Native | Oxy | SerumUI | Batatui | BloodKit |
|---|---|---|---|---|---|---|---|
| **Draws with** | AppKit and UIKit controls | Its own controls, on the GPU | React Native's Fabric renderer: real iOS and Android views | `ui`'s components, or the system web view | `ui` | Terminal cells | Its own shaders, straight to Metal |
| **Looks like the system** | Yes: Liquid Glass, Dark Mode, accent colours come from the controls | No: its own themes | Yes, on phones | Native: no. Web view: your HTML | No: its own palettes | Your terminal | No: its own glass panels |
| **macOS** | Yes, macOS 26 | Yes | Browser preview only | Planned | Through `ui` | In a terminal | Yes, macOS 15 and later |
| **iPhone** | Yes, iOS 26 | `ui.ios.Surface` | Yes, iOS 17 and later | No | Through `ui` | No | Simulator only, iOS 17.4 and later; untested on devices |
| **Android** | No | Yes | Yes, Android 9 and later | No | Through `ui` | No | No |
| **Windows and Linux** | No | Yes, Windows experimental | Not as an app | Windows; Linux with the web view | Through `ui` | In a terminal | No |
| **Browser** | No | Yes, `ui.web` | Yes, as a preview | No | Through `ui.web` | No | No |
| **Screen readers** | VoiceOver, through the system's controls | Yes, except on Linux | Not stated | Not stated | Through `ui` | Not stated | Not stated |
| **Guidelines checked by the compiler** | Yes: 13 rules refused, and an audit in tests | No | No | No | No | No | No |
| **Custom drawing and animation** | Charts and simple shapes; no animation | Yes: canvas, images, motion | Yes: springs in Blood | Through `ui`, or in HTML | Yes: springs | Yes: charts and widgets | Yes: Metal shaders and particles |
| **Tests without a device** | Yes: screens are data, plus `plasma.audit` | Yes: `ui.FakeShell` | Yes: `native.Test` | Not stated | Yes: headless scene tests | Not stated | Yes, on a Mac: `blood test`, and an offscreen profiler |
| **Hot reload** | No | Not stated | Yes, with Expo | Not stated | Not stated | Not stated | Not stated |
| **Inside the app besides Blood** | Nothing | Its renderer; `wgpu-native` on Linux | React Native and Expo: about 30 MB, of which the Blood part is 384 KB | A web view, or `ui` | `ui` | Nothing | Nothing |
| **To build it you need** | Blood; Xcode 26 to link | Blood; Xcode tools, or Clang and Vulkan | Blood, Node, Expo, a WebAssembly clang | Blood and `oxy`; Node for web views | Blood; Python for its installer | Blood | Blood; Xcode's command line tools, or full Xcode for the simulator |
| **Stage** | Early; runs Garden on TestFlight | Official, in Blood's repository | Early alpha, tried on simulators | First usable version | 69 components | Experimental | A demo, with reusable modules |

## The trade-offs in Plasma

What Plasma gains comes from one decision: it draws no control itself.

**It gains**

- An app that is indistinguishable from one written in Swift, and that changes with each new macOS and iOS without being redrawn.
- Accessibility, keyboard use, Dark Mode and Dynamic Type from Apple, not from a reimplementation.
- Rules that can't be forgotten: a screen that breaks one of [the guidelines](/guidelines/) doesn't compile.
- Nothing extra inside the app. A Plasma app opens faster than TextEdit and uses less memory ([Measuring apps](/measuring/)).

**It gives up**

- Every platform that isn't Apple's.
- Anything Apple has no control for: a canvas, a custom chart, a game.
- Speed of iteration: there is no hot reload, and linking needs a Mac with Xcode 26.
- Freedom of layout: screens are built from Plasma's views, so an unusual design waits for a new view.

## Choosing

| If you want | Use |
|---|---|
| A Mac or iPhone app that feels exactly like Apple's | Plasma |
| One app on desktop, phone and browser with one look | Blood `ui`, perhaps with SerumUI's components |
| An iOS and Android app, developed with hot reload | Blood Native |
| A Windows desktop app today, or an interface in HTML | Oxy |
| A tool that lives in the terminal | Batatui |
| Generative visuals or a game's HUD, drawn with Metal on a Mac | BloodKit |

They can share code. Plasma keeps the model and its screens in a package with no capabilities, so the model and its tests can be reused under another toolkit's renderer.

## A note on the name

[hlix-ai/plasma](https://github.com/hlix-ai/plasma), also in awesome-blood, is a web framework for HTTP APIs, inspired by FastAPI. It is a different project and isn't related to this one.
