---
title: Install
description: What you need, how to try the tour, and how to add Plasma to your own project as a pinned submodule.
---

## Requirements

| To | You need |
|---|---|
| Write screens and run their tests | [Blood 0.0.23](https://github.com/anomalyco/blood/releases/tag/v0.0.23), on macOS or Linux |
| Build and run a Mac app | A Mac with Apple silicon and macOS 26 |
| Build an iPhone app, or bundle and sign anything | Xcode 26 with the iOS 26 SDK |
| Run the use-case tests | Python 3 and [Robot Framework](https://robotframework.org) |

Plasma pins its toolchain in `workspace.blood`, so `blood` refuses to build it with another version.

## Try the tour

The tour is a small app that shows each part of Plasma: words, controls, a table and a page in sections.

```sh
git clone https://github.com/joe307bad/plasma && cd plasma
blood test examples/tour/core
blood build tour.mac.main -o target/tour-mac
target/tour-mac
```

`target/tour-mac --show table` opens it at one place in its sidebar. The names are `welcome`, `controls`, `table` and `sections`.

![The tour's controls on a Mac: a counter with a stepper and a meter, and a greeting form](shot:tour-controls)
![The tour's controls on an iPhone](shot:tour-iphone-controls)

With Xcode 26, the same tour runs in the iPhone simulator:

```sh
sh phone/bundle.sh tour.phone tour_main "Plasma Tour" com.joebad.plasmatour 1.0 1 sim target/phone examples/tour/icon.png
sh phone/photograph.sh "target/phone/Plasma Tour.app" com.joebad.plasmatour target/shots controls=controls
```

## Add Plasma to a project

The renderers call AppKit and UIKit through Blood's foreign-function interface. Blood allows that only for packages in your own workspace, never for ones it fetches as dependencies. So Plasma goes into your project as a git submodule, pinned to a commit:

```sh
git submodule add https://github.com/joe307bad/plasma.git plasma
git -C plasma checkout COMMIT
git add plasma .gitmodules
```

Then list its packages as members of your workspace:

```blood
Workspace {
    members: ["plasma/core", "plasma/mac", "plasma/phone", "myapp", "myapp/mac"]
    toolchain: "0.0.23"
}
```

Anyone who clones your project runs `git submodule update --init` once. To move to a newer Plasma, check out another commit inside `plasma/` and commit the change: your history then records exactly which Plasma each build used.

## Split your app in two

Keep the description of your screens apart from the program that draws them. The first package depends on `plasma` alone, with no capabilities and no FFI, so it can only describe screens, and its tests run anywhere:

```blood
Package {
    name: "myapp"
    src: "."
    caps: []
    deps: [Dep { name: "plasma" }]
}
```

The package with `main` adds the renderer, and is the only one allowed to reach the system:

```blood
Package {
    name: "myapp.mac"
    src: "."
    entry: "myapp.mac.main"
    caps: []
    deps: [Dep { name: "myapp" }, Dep { name: "plasma" }, Dep { name: "plasma.mac", allow_ffi: true }]
}
```

## Only the description, as a dependency

`plasma` itself has no FFI. A package that only describes screens, such as a shared model in another repository, can take it as an ordinary git dependency:

```blood
Dep { name: "plasma", source: .Git { url: "https://github.com/joe307bad/plasma.git", rev: "COMMIT", path: "core" } }
```

`blood pkg lock` records the commit and a hash of what it fetched.
