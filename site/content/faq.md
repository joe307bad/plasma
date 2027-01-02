---
title: FAQ
description: Common questions about Plasma, Blood, SwiftUI, the App Store and what comes next.
---

## Why not SwiftUI?

SwiftUI is Swift, and Plasma exists so that an app can be written in one language, Blood, from its model to its screens. Plasma also does something SwiftUI doesn't: it refuses to compile a screen that breaks one of Apple's guidelines, where that can be known while compiling.

## Is it a web view?

No. Every control is AppKit's or UIKit's own. There is no HTML, no JavaScript engine. Only a `Drawing`, such as a chart, is made of shapes the app describes.

## Can I draw something of my own?

Yes, such as a chart: a [`Drawing`](/views/#drawings) is lines, areas, boxes, dots and words in the system's colours, with words for VoiceOver. It can't be pressed or animated, but [limits](/views/#limits-beside-a-drawing) can be dragged beside it. There are no controls of your own: standard ones are what Plasma can check. A new kind of content is added as a new `View` case, drawn by both renderers and covered by the audit.

## Does it work on iPad, watchOS or visionOS?

An iPad runs the iPhone app, filling the screen, with places in a sidebar: see [iPhone and iPad](/iphone/). There is nothing for watchOS or visionOS.

## Can I use it from Linux?

You can write screens, test them, audit them and type-check the renderers on Linux. Linking a Mac or iPhone app needs a Mac with Xcode 26.

## How does a fetched package get to call AppKit?

Only because you say so. Blood refuses a dependency that calls C or Objective-C unless its `Dep` has `allow_ffi: true`, and one that the system calls back unless `allow_callbacks` names each callback. `plasma` alone, the description, needs neither. [Install](/install/) shows both.

## Will an app built with it pass App Store review?

Garden, built with Plasma, is on TestFlight. Passing Plasma's checks is not the same as passing review, though: review also judges content, privacy and behaviour, and a Mac app should keep its files in its own container: see [Shipping an app](/shipping/). No app built with Plasma has been through review yet.

## How stable is the API?

Not yet. Blood is pre-alpha and Plasma changes with what its apps need. Pin a commit and move it on purpose.

## What is planned?

The scenarios and use cases in [`.garden/garden.toml`](https://github.com/joe307bad/plasma/blob/main/.garden/garden.toml) are the roadmap.

## Why "Plasma"?

Plasma is the clear, translucent part of blood, as Liquid Glass is the translucent layer of Apple's interface.

## How is this site made?

In Blood, with [blood-web](https://github.com/anomalyco/blood-web). The pages are Markdown in `site/content`, turned into static HTML by `site/main.blood`. It ships one stylesheet and no JavaScript.
