---
title: Install
description: What you need, how to try the tour, and how to add Plasma to your own project as a dependency.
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

`target/tour-mac --show table` opens it at one place in its sidebar. The names are `welcome`, `controls`, `table`, `sections`, `list`, `pictures`, `drawing` and `waiting`. Its pictures come with a bundle; without one, copy them beside the program: `mkdir -p target/records && cp examples/tour/pictures/lake.jpg examples/tour/pictures/moves.gif examples/tour/icon.png target/records`.

![The tour's controls on a Mac: a counter with a stepper and a meter, and a greeting form](shot:tour-controls)
![The tour's controls on an iPhone](shot:tour-iphone-controls)

With Xcode 26, the same tour runs in the iPhone simulator:

```sh
sh phone/bundle.sh tour.phone tour_main "Plasma Tour" com.joebad.plasmatour 1.0 1 sim target/phone examples/tour/icon.png examples/tour/pictures/lake.jpg examples/tour/pictures/moves.gif examples/tour/icon.png
sh phone/photograph.sh "target/phone/Plasma Tour.app" com.joebad.plasmatour target/shots controls=controls
```

## Add Plasma to a project

Plasma is an ordinary Blood package. Releases have tags, `v0.0.1`, `v0.0.2` and so on, each made after all of its tests passed, and the [releases](https://github.com/joe307bad/plasma/releases) list what changed. Name the packages you use with a tag and the folder each lives in:

```blood
Dep { name: "plasma", source: .Git { url: "https://github.com/joe307bad/plasma.git", tag: "v0.0.13", path: "core" } }
```

`blood pkg lock` fetches it and records the commit and a hash of what it fetched in `package.lock`, so every build uses exactly that Plasma. Until you run it, Blood refuses to build or test. To move to a newer one, change the tag and lock again.

## Split your app in two

Keep the description of your screens apart from the program that draws them. The first package depends on `plasma` alone, with no capabilities and no FFI, so it can only describe screens, and its tests run anywhere:

```blood
Package {
    name: "myapp"
    src: "."
    caps: []
    deps: [Dep { name: "plasma", source: .Git { url: "https://github.com/joe307bad/plasma.git", tag: "v0.0.13", path: "core" } }]
}
```

The package with `main` adds the renderer, and is the only one allowed to reach the system:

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

`allow_ffi` lets `plasma.mac` call AppKit, and `allow_callbacks` names the functions AppKit calls back: the rows of tables and lists, drawings, the toolbar's items, files that are dropped or pasted, and links opened from elsewhere. Blood refuses to build until both are granted, so no dependency reaches the system without your say. An iPhone app depends on `plasma.phone` the same way, with `path: "phone"` and:

```blood
allow_callbacks: ["plasma_phone_answer", "plasma_phone_awake", "plasma_phone_close", "plasma_phone_copied", "plasma_phone_documents", "plasma_phone_drag", "plasma_phone_draw", "plasma_phone_drop", "plasma_phone_frame", "plasma_phone_ink", "plasma_phone_less", "plasma_phone_list_cell", "plasma_phone_list_chosen", "plasma_phone_list_count", "plasma_phone_list_head", "plasma_phone_list_parts", "plasma_phone_list_search", "plasma_phone_list_title", "plasma_phone_more", "plasma_phone_photos", "plasma_phone_picked", "plasma_phone_ready", "plasma_phone_rest", "plasma_phone_row", "plasma_phone_rows", "plasma_phone_tab", "plasma_phone_tint", "plasma_phone_yes"]
```

