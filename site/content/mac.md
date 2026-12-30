---
title: Mac
description: Running an app with plasma.mac.run, reading fields, menus, links into the app, and what the window does by itself.
---

## run

```blood
pub fn run<S>(name: str, move state: S, draw: |S| -> plasma.Screen, on: |mut S, move plasma.Msg| -> (), link: Option<plasma.Msg> = .None, work: Option<plasma.mac.Work> = .None)
```

| Argument | What it is |
|---|---|
| `name` | The app's name, in its menus and the About panel |
| `state` | The model, which `run` owns from now on |
| `draw` | Turns the model into a screen |
| `on` | Changes the model when a message arrives |
| `link` | What `on` hears when a link to the app is opened |
| `work` | Does the slow work a screen asks for: see [below](#slow-work) |

`run` needs the `plasma.mac.Kit` service and returns when the window is closed:

```blood
pub fn main() {
    provide { std.sys.Host, plasma.mac.Kit } {
        plasma.mac.run<Model>("My App", Model {}, |m: Model| -> plasma.Screen { draw(m) }, |mut m: Model, move msg: plasma.Msg| { on(mut m, msg) })
    }
}
```

## The window

`run` opens one window, centred, with:

- a sidebar, when the screen has places or choices
- a toolbar with Back and Forward, the main-view switch, the tools and the main action
- the body in a scrolling column

Everything in it is an AppKit control, so it takes Liquid Glass, Dark Mode, accent colours, Full Keyboard Access and VoiceOver from the system.

## Menus

Every app gets the standard menus: the app menu with About, Hide and Quit; Edit with Undo, Cut, Copy, Paste and Select All; and Window with Close and Minimize, each with its usual shortcut.

## Fields

`plasma.mac.typed()` returns what the screen's field or editor holds now. Read it in `on`, when the button that uses it is pressed. Fields aren't sent on every keystroke, so typing never redraws the screen under the cursor.

## Links into the app

`mac/bundle.sh` registers a URL scheme, the last part of the app's identifier: `com.example.garden` gets `garden://`. When such a link is opened, `run` sends the `link` message, and `plasma.mac.opened_link()` returns the link, once:

```blood
plasma.mac.run<Model>(NAME, Model {}, draw_it, on_it, .Some(plasma.Msg { kind: LINKED }))

// in on:
if msg.kind == LINKED { if plasma.mac.opened_link() is .Some(l) { m.join(l) } }
```

## Slow work

When a screen's [`work`](/views/#progress-and-slow-work) asks for something, `run` calls the function in `work` on another thread. It is an exported function, so that nothing of the model can be shared with that thread by accident:

```blood
@c_fn("myapp_work") pub fn work(_this: plasma.mac.Obj, _cmd: plasma.mac.Sel, job: plasma.mac.Obj) {
    provide { plasma.mac.Kit } {
        for i in 0..100 {
            if !plasma.mac.wanted(job) { return }
            do_a_part(i)
            plasma.mac.tell(plasma.Msg { kind: DONE_SO_FAR, arg: i + 1 })
        }
    }
}
```

`tell` sends a message to `on`, as if something had been pressed. `wanted` turns false when the screen no longer asks for the work, and `job_of(job)` is the message that asked. The package names the symbol, `ffi: Ffi { symbols: ["myapp_work"] }`, and an `extern service` hands it to `run`, as in the tour's [`examples/tour/mac/main.blood`](https://github.com/joe307bad/plasma/blob/main/examples/tour/mac/main.blood).

## Other helpers

| Function | Does |
|---|---|
| `plasma.mac.browse(page)` | Opens a web page in the default browser |
| `plasma.mac.app_folder()` | The app bundle's resources folder, for files bundled with it |

## Without a bundle

A program built with `blood build` runs as it is, which is how you develop. It shows a generic icon in the Dock, and it isn't sandboxed until it is bundled. [Shipping an app](/shipping/) covers bundles.
