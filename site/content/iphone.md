---
title: iPhone
description: How an iPhone app starts, the callbacks UIKit calls, moving between screens, and the launch options for tests.
---

![The tour on an iPhone: its list of places](shot:tour-iphone-welcome)
![The tour's table on an iPhone](shot:tour-iphone-table)
![The tour's Settings tab on an iPhone](shot:tour-iphone-settings)

The same screens work on an iPhone. What differs is how the app starts: UIKit owns the main loop and calls the app, so an iPhone app is a few exported functions rather than one `run`.

## The callbacks

An app exports four C functions and hands them to `plasma.phone.start`, which never returns:

| Callback | Called when | Usually calls |
|---|---|---|
| `opened` | the app's window appears | `plasma.phone.open` with the first screen of each main view |
| `chosen` | a row of the first list is tapped | `plasma.phone.enter` with that place's screen |
| `pressed` | a button, link or dot is tapped | `enter` for a new screen, `update` to redraw this one |
| `linked` | a link to the app is opened while it runs | whatever the link asks for |

A fifth, `work`, is optional: see [Slow work](#slow-work).

Plasma keeps no state for the app. Each callback loads the model, applies the message and draws. `plasma.phone.here(this)` gives the message the screen on top was opened with, so going back needs no bookkeeping.

## A skeleton

```blood
@c_fn("myapp_opened") pub fn opened(this: plasma.phone.Obj, _cmd: plasma.phone.Sel, scene: plasma.phone.Obj, _session: plasma.phone.Obj, options: plasma.phone.Obj) {
    provide { std.sys.Host, plasma.phone.Kit } {
        plasma.phone.open(this, scene, myapp.NAME, [myapp.draw(load())])
    }
}

@c_fn("myapp_pressed") pub fn pressed(this: plasma.phone.Obj, _cmd: plasma.phone.Sel, control: plasma.phone.Obj) {
    provide { std.sys.Host, plasma.phone.Kit } {
        let msg = plasma.phone.message_of(this, control) ?? return
        let m = load()
        myapp.on(mut m, msg)
        plasma.phone.update(this, msg, myapp.draw(m))
    }
}
```

The package names its exported symbols, such as `ffi: Ffi { symbols: ["myapp_opened", "myapp_pressed"] }`, and an `extern service` hands them to `start`. The tour's iPhone app, [`examples/tour/phone/main.blood`](https://github.com/joe307bad/plasma/blob/main/examples/tour/phone/main.blood), is a complete example in about 100 lines: it keeps its model in a file between callbacks, opens at a place for `-PlasmaOpen`, and audits every screen for `-PlasmaAudit`. Garden's [`garden/phone/main.blood`](https://github.com/joe307bad/blood/blob/main/garden/phone/main.blood) is a larger one.

## Moving between screens

| Function | Does |
|---|---|
| `open(this, scene, name, screens)` | Shows the first screens, one per main view. Several make a tab bar |
| `enter(this, msg, screen, animated)` | Pushes a screen, with the usual back button and swipe |
| `update(this, msg, screen)` | Redraws the screen on top |
| `renew(this, i, name, screen)` | Redraws the first screen of main view `i` |
| `turn(this, i)` | Changes to main view `i` |
| `home(this)` | Goes back to the first screen |
| `is_deep(this)` | Whether a screen is pushed on top of the first |

A first screen with places lists those at level 0. One without shows its content. Every other screen is pushed on top.

## Slow work

When a screen's [`work`](/views/#progress-and-slow-work) asks for something, Plasma calls the `work` callback on another thread:

```blood
@c_fn("myapp_work") pub fn work(this: plasma.phone.Obj, _cmd: plasma.phone.Sel, job: plasma.phone.Obj) {
    provide { plasma.phone.Kit } {
        for i in 0..100 {
            if !plasma.phone.wanted(this, job) { return }
            do_a_part(i)
            plasma.phone.tell(this, plasma.Msg { kind: DONE_SO_FAR, arg: i + 1 })
        }
    }
}
```

`tell` calls `pressed` on the main thread with that message. The person may have gone to another screen by then, so draw the screen they are on.

## Timers

`plasma.phone.later(this, msg, seconds)` sends a message after a while; `soon` sends it on UIKit's next round. `keep_fresh(this, msg)` sends one whenever the app comes back to the foreground.

## Launch options for tests

A simulator can't be tapped from a script, so an app reads launch options:

| Option | Read with | Effect |
|---|---|---|
| `-PlasmaOpen PATH` | `plasma.phone.asked_for()` | The app opens at `PATH`, as it decides |
| `-PlasmaAudit 1` | `plasma.phone.auditing()` | The app checks its screens with `plasma.phone.audit(this)` |
| `-PlasmaType TEXT -PlasmaPress KIND` | `plasma.phone.act_as_asked(this)` | Fills in the field, or searches the list, and presses a button with that message kind |

`phone/photograph.sh` uses them to open and photograph every screen. See [Testing](/testing/).

## Build one

The tour, for the simulator:

```sh
sh phone/bundle.sh tour.phone tour_main "Plasma Tour" com.joebad.plasmatour 1.0 1 sim target/phone examples/tour/icon.png examples/tour/pictures/lake.jpg examples/tour/icon.png
sh phone/photograph.sh "target/phone/Plasma Tour.app" com.joebad.plasmatour target/shots welcome= table=table
```

In general:

```sh
sh plasma/phone/bundle.sh PACKAGE ENTRY NAME IDENTIFIER VERSION BUILD sim OUT_DIR ICON.png
```

`sim` links for the simulator and `device` for a phone. Only Apple's linker and asset compiler touch the app; there is no Xcode project. An app icon may not have an alpha channel, even an opaque one, so JPEG is the safe choice. Files named after the icon are copied into the app.

## What an iPhone can't do yet

Destructive buttons stay disabled, because the renderer can't ask for confirmation. There is no iPad layout.
