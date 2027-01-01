---
title: iPhone and iPad
description: How an iPhone and iPad app starts, the callbacks UIKit calls, moving between screens, and the launch options for tests.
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
| `open_in(this, i)`, `renew_page(this, i, screen)` | What is open on top of main view `i`, and drawing it again. Each tab keeps its pages, so do this for all of them when what they show has changed |
| `turn(this, i)` | Changes to main view `i` |
| `back(this)` | Goes back one page, as the back button does: after something was done on a page with a form |
| `home(this)` | Goes back to the first screen |
| `is_deep(this)` | Whether a screen is pushed on top of the first |

A first screen with places lists those at level 0. One without shows its content. Every other screen is pushed on top.

## On an iPad

The same app runs on an iPad and fills its screen. Nothing in the app needs to change:

- A main view with places, or with choices, shows them in a sidebar, beside the one that is open. The list is the one an iPhone shows first. `open` shows the place that `selected` names, or the choice's `chosen` pick.
- `enter` with a message of the sidebar's opens that place beside it, whichever button or link led there. With any other message it goes deeper inside the page, with a back button.
- `renew` redraws the sidebar, and `update` the page. `is_deep` is always true beside a sidebar, as the page is a place of its own.
- A view without places fills the screen. Text keeps to a width that is easy to read.
- Main views are tabs at the top.

![The tour on an iPad: its places in a sidebar, and the table beside them](shot:tour-ipad-table)
![The tour's Settings on an iPad](shot:tour-ipad-settings)

In a window too narrow for both, UIKit shows the sidebar and the page one at a time, as on an iPhone.

`plasma.phone.layout(this)` says how big the window and its sidebar are, and `plasma.phone.choose(this, i)` does what tapping row `i` of the sidebar would, for tests.

An app built with `phone/bundle.sh` says it is for both. The App Store then asks for iPad screenshots too, and doesn't let a later version drop the iPad.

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

## Sheets and alerts

A screen's `sheet` comes up over it, with Cancel and the button that goes on in its bar, and only those two put it away, so nothing typed is lost to a swipe. Its `alert`, and the question before a destructive button, are UIKit's own. What is pressed or chosen in any of them reaches `pressed` like everything else, and `message_of` says what it means, so an app needs nothing more than `update`. `message_of` returns nothing for a destructive button until its question is answered.

## Files people give

`plasma.phone.choose_files(this, msg, from_photos, kinds)` opens the system's own picker, for Photos or else for Files. It shows them in a process of its own, so the app asks no leave to see anybody's photos. When something was picked, `pressed` is called with `msg`, and `plasma.phone.words_with(control)` has the paths, a line each. They are copies, in the app's folder for temporary files: move what has to stay. If nothing was picked, nothing is called.

`plasma.phone.ask_which(this, question, ways)` lets the person say which of several ways to go, and `plasma.phone.say(this, title, words)` says something that has to be read, such as why a file can't be used:

```blood
// in pressed:
if msg.kind == ADD { plasma.phone.ask_which(this, "Add Files", [("Photos", plasma.Msg { kind: PHOTOS }), ("Files", plasma.Msg { kind: BROWSE })]); return }
if msg.kind == PHOTOS || msg.kind == BROWSE { plasma.phone.choose_files(this, plasma.Msg { kind: GIVEN }, msg.kind == PHOTOS, ["public.image"]); return }
if msg.kind == GIVEN { for path in plasma.phone.words_with(control).split("\n") { m.take(path) } }
```

## Timers

`plasma.phone.later(this, msg, seconds)` sends a message after a while; `soon` sends it on UIKit's next round. `keep_fresh(this, msg)` sends one whenever the app comes back to the foreground.

## Launch options for tests

A simulator can't be tapped from a script, so an app reads launch options:

| Option | Read with | Effect |
|---|---|---|
| `-PlasmaOpen PATH` | `plasma.phone.asked_for()` | The app opens at `PATH`, as it decides |
| `-PlasmaAudit 1` | `plasma.phone.auditing()` | The app checks its screens with `plasma.phone.audit(this)` |
| `-PlasmaType TEXT -PlasmaPress KIND` | `plasma.phone.act_as_asked(this)` | Fills in the field, or searches the list, and presses a button with that message kind |
| `-PlasmaChoose LABEL/NUMBER` | `plasma.phone.act_as_asked(this)` | Chooses an option, from 0, of the menu with that name. With only a name, presses the button that asks first |
| `-PlasmaFiles PATHS` | `plasma.phone.choose_files` | These were picked, a line each, and no picker opens |
| `-PlasmaEdit STEPS` | `plasma.phone.act_as_asked(this)` | Uses the editor, as `PLASMA_EDIT` does [on a Mac](/testing/), but for `key` |

`phone/photograph.sh` uses them to open and photograph every screen, on an iPhone or, with `DEVICE=ipad`, on an iPad. See [Testing](/testing/).

## Build one

The tour, for the simulator:

```sh
sh phone/bundle.sh tour.phone tour_main "Plasma Tour" com.joebad.plasmatour 1.0 1 sim target/phone examples/tour/icon.png examples/tour/pictures/lake.jpg examples/tour/pictures/moves.gif examples/tour/icon.png
sh phone/photograph.sh "target/phone/Plasma Tour.app" com.joebad.plasmatour target/shots welcome= table=table
```

In general:

```sh
sh plasma/phone/bundle.sh PACKAGE ENTRY NAME IDENTIFIER VERSION BUILD sim OUT_DIR ICON.png
```

`sim` links for the simulator and `device` for a phone. Only Apple's linker and asset compiler touch the app; there is no Xcode project. An app icon may not have an alpha channel, even an opaque one, so JPEG is the safe choice. Files named after the icon are copied into the app.

## What an iPhone can't do yet
