---
title: Your first app
description: Build a small Mac app with a counter, a sidebar and a test, from an empty folder.
---

This page builds a counter for the Mac. It assumes you have [installed](/install/) Blood and a Mac with macOS 26.

## Make the project

```sh
mkdir counter && cd counter && git init
mkdir -p app mac
```

`workspace.blood`, in the `counter` folder, names your packages. There is one so far. Plasma isn't in the list, because it is fetched, not copied in:

```blood
Workspace {
    members: ["app"]
    toolchain: "0.0.23"
}
```

## Describe the screen

`app/package.blood`:

```blood
Package {
    name: "counter"
    src: "."
    caps: []
    deps: [Dep { name: "plasma", source: .Git { url: "https://github.com/joe307bad/plasma.git", tag: "v0.0.13", path: "core" } }]
}
```

`app/counter.blood` holds everything the app knows and shows:

```blood
namespace counter

pub const NAME: str = "Counter"

/// Everything the app remembers. Everything it shows comes from this.
pub struct Model { pub count: u64 = 0 }

pub const ADD: u32 = 1
pub const RESET: u32 = 2

pub fn draw(m: Model) -> plasma.Screen {
    let add = plasma.Button.icon(.Play, "Add One", plasma.Msg { kind: ADD })
    let s = plasma.Screen.new("Counter", plasma.Primary.action(add))
    s.subtitle = "Press Add One in the toolbar"
    s.body.push(.Group { title: "Count", items: [
        plasma.text("${m.count}", .LargeTitle)
        .Press { button: plasma.Button.new("Reset", plasma.Msg { kind: RESET }).enabled_if(m.count > 0) }
    ] })
    s
}

pub fn on(mut m: Model, msg: plasma.Msg) {
    match msg.kind {
        ADD => m.count += 1
        RESET => m.count = 0
        _ => {}
    }
}
```

`Screen.new` takes the screen's one main action. On a Mac it is the prominent button in the toolbar. A screen without one says so with `plasma.Primary.none()`: leaving the question open doesn't compile.

## Test it

Put a test beside it, in `app/counter_test.blood`. It runs anywhere, because the screen is only data:

```blood
namespace counter

test "Add One counts, and the screen keeps Apple's guidelines" {
    let m = Model {}
    on(mut m, plasma.Msg { kind: ADD })
    on(mut m, plasma.Msg { kind: ADD })
    assert "${draw(m).body}".contains("2")
    assert plasma.audit(draw(m)) == []
}
```

Fetch Plasma, then run the test:

```sh
blood pkg lock
blood test app
```

`blood pkg lock` writes `package.lock`, which records exactly which Plasma you use. Commit it, and run the command again whenever you change a package's `deps`: Blood builds nothing until the two agree.

`plasma.audit` returns what is wrong with a screen's words and structure. An empty list means nothing is.

## Draw it on a Mac

`mac/package.blood`:

```blood
Package {
    name: "counter.mac"
    src: "."
    entry: "counter.mac.main"
    caps: []
    deps: [
        Dep { name: "counter" }
        Dep { name: "plasma", source: .Git { url: "https://github.com/joe307bad/plasma.git", tag: "v0.0.13", path: "core" } }
        Dep { name: "plasma.mac", allow_ffi: true, allow_callbacks: ["plasma_dragged", "plasma_draw", "plasma_dropped", "plasma_idle", "plasma_ink", "plasma_links", "plasma_list_cell", "plasma_list_count", "plasma_pasted", "plasma_point", "plasma_row_count", "plasma_row_view", "plasma_screen_again", "plasma_screen_begun", "plasma_screen_ended", "plasma_screen_found", "plasma_screen_frame", "plasma_screen_stopped", "plasma_tool_item", "plasma_tool_names", "plasma_yes"], source: .Git { url: "https://github.com/joe307bad/plasma.git", tag: "v0.0.13", path: "mac" } }
    ]
}
```

`mac/main.blood`:

```blood
namespace counter.mac

pub fn main() {
    provide { std.sys.Host, plasma.mac.Kit } {
        plasma.mac.run<counter.Model>(
            counter.NAME,
            counter.Model {},
            |m: counter.Model| -> plasma.Screen { counter.draw(m) },
            |mut m: counter.Model, move msg: plasma.Msg| { counter.on(mut m, msg) },
        )
    }
}
```

Add the new package to `workspace.blood`:

```blood
Workspace {
    members: ["app", "mac"]
    toolchain: "0.0.23"
}
```

It has a dependency of its own, `plasma.mac`, so lock again, then build:

```sh
blood pkg lock
blood build counter.mac.main -o target/counter
target/counter
```

A window opens with a toolbar, the Add One button and the count. `run` returns when the window closes.

## Add a sidebar

Places are destinations in the sidebar. A place's message should select something, never do something. Here the model remembers the chosen place, `on` changes it when a `GO` arrives, and `draw` chooses what the body holds by it. Replace what is in `app/counter.blood` with:

```blood
namespace counter

pub const NAME: str = "Counter"

/// Everything the app remembers. Everything it shows comes from this.
pub struct Model { pub count: u64 = 0, pub place: u64 = 0 }

pub const ADD: u32 = 1
pub const RESET: u32 = 2
pub const GO: u32 = 3

pub fn draw(m: Model) -> plasma.Screen {
    let add = plasma.Button.icon(.Play, "Add One", plasma.Msg { kind: ADD })
    let s = plasma.Screen.new("Counter", plasma.Primary.action(add))
    s.places.push(plasma.Place { title: "Count", symbol: .Leaf, message: plasma.Msg { kind: GO, arg: 0 } })
    s.places.push(plasma.Place { title: "About", symbol: .Info, message: plasma.Msg { kind: GO, arg: 1 } })
    s.selected = m.place
    if m.place == 1 {
        s.body.push(plasma.text("Counts how often you press Add One.", .Body))
    } else {
        s.subtitle = "Press Add One in the toolbar"
        s.body.push(.Group { title: "Count", items: [
            plasma.text("${m.count}", .LargeTitle)
            .Press { button: plasma.Button.new("Reset", plasma.Msg { kind: RESET }).enabled_if(m.count > 0) }
        ] })
    }
    s
}

pub fn on(mut m: Model, msg: plasma.Msg) {
    match msg.kind {
        ADD => m.count += 1
        RESET => m.count = 0
        GO => m.place = msg.arg
        _ => {}
    }
}
```

The test still holds, and the window now has a sidebar:

```sh
blood test app
blood build counter.mac.main -o target/counter
target/counter
```

That is the whole pattern: every change goes through `on`, and every screen comes from `draw`.

## Make it an app

`mac/bundle.sh`, in Plasma's repository, wraps the program in a sandboxed `.app` with an icon, ready for TestFlight. [Shipping an app](/shipping/) covers it.
