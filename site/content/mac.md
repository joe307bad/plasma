---
title: Mac
description: Running an app with plasma.mac.run, reading fields, menus, links into the app, and what the window does by itself.
---

## run

```blood
pub fn run<S>(name: str, move state: S, draw: |S| -> plasma.Screen, on: |mut S, move plasma.Msg| -> (), link: Option<plasma.Msg> = .None, work: Option<plasma.mac.Work> = .None, news: Option<plasma.Msg> = .None, files: Option<plasma.Msg> = .None, records: Option<plasma.Msg> = .None)
```

| Argument | What it is |
|---|---|
| `name` | The app's name, in its menus and the About panel |
| `state` | The model, which `run` owns from now on |
| `draw` | Turns the model into a screen |
| `on` | Changes the model when a message arrives |
| `link` | What `on` hears when a link to the app is opened |
| `work` | Does the slow work a screen asks for: see [below](#slow-work) |
| `news` | What `on` hears after another thread called `plasma.mac.wake()`: see [below](#news-from-another-thread) |
| `files` | What `on` hears when somebody drops files on the window or pastes them: see [below](#files-people-give) |
| `records` | What `on` hears while part of the screen is recorded: see [below](#recording-part-of-the-screen) |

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

Between Edit and Window are three menus made from the screen, so everything on it can be used from the keyboard whatever System Settings says about moving with Tab:

- **View** has the app's main views, with Command-1, Command-2 and so on. One called Settings has Command-comma.
- **Go** has Back (Command-[) and Forward (Command-]), the choices above the sidebar, and its places.
- **Actions** has the main action (Command-Return), the tools, and an item for every control in the body. A switch has a check mark, a menu and segments have their options, a slider and a stepper have Increase and Decrease, and a field or a date is where the keyboard goes.

While a sheet is up, Actions has the sheet's controls, and the rest is dimmed. There is nothing to write: `plasma.commands(screen)` makes them, and your tests can call it too.

## Fields

`plasma.mac.typed_in("Title")` returns what the field or editor of that name holds now, in the sheet if there is one. `plasma.mac.typed()` is for a screen with only one. Read it in `on`, when the button that uses it is pressed. Fields aren't sent on every keystroke, so typing never redraws the screen under the cursor. When something else changes the screen, what was typed, the keyboard's place and the scrolling stay: see [Fields and editors](/views/#fields-and-editors).

## Sheets and alerts

A sheet, an alert and the question before a destructive button all hang from the window, and none stops the app: a timer or a toast goes on behind them. Return goes on, and Escape cancels.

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

## News from another thread

`work` belongs to a screen, and ends with it. An app that keeps threads of its own, such as one that asks a server for changes, has them call `plasma.mac.wake()` when something is ready. `run` then sends the `news` message to `on`, on the window's thread, and draws the screen again. The page stays where the reader had scrolled to.

```blood
fn ask(found: std.sync.Channel<str>) needs { std.tasks.Tasks, plasma.mac.Waker } {
    let _ = found.try_send(ask_the_server())
    plasma.mac.wake()
}

// in on:
if msg.kind == NEWS { loop { m.lines.push(found.try_recv() catch { _ => break }) } }
```

`wake` carries nothing, so what was found waits in a channel. Several calls may arrive as one message: take everything that is there. It needs only the `plasma.mac.Waker` service, provided in `main` beside `plasma.mac.Kit`, which other threads can't use. The message is `run`'s argument after `link` and `work`: `.None, .None, .Some(plasma.Msg { kind: NEWS })` for an app with neither.

## Files people give

`plasma.mac.choose_files(kinds)` asks for files in the system's panel, waits for the answer, and returns their paths, or none. `kinds` are the system's names of what may be chosen, such as `public.image` and `public.movie`.

With a `files` message, people can also drop files on the window and paste them, whichever page shows. `plasma.mac.given_files()` then returns their paths, once. A picture that was copied and is no file yet, such as part of the screen, is one called `Pasted.png`, which the next one replaces. While a text has the keyboard, Paste is for the text.

```blood
// in on:
if msg.kind == CHOOSE { m.take(plasma.mac.choose_files(["public.image"])) }
if msg.kind == GIVEN { m.take(plasma.mac.given_files()) }
```

Anything can be dropped, so the app checks what it was given and says what it can't use. A bundled app can read these files and no others outside its own folder, and only until it quits: copy what has to stay.

For tests, `PLASMA_FILES` has the paths that `choose_files` returns, a line each, and no panel opens. `PLASMA_CLIPBOARD` is the name of a clipboard to paste from instead of everybody's.

## Recording part of the screen

`plasma.mac.record_area(file, most)` turns the pointer into a crosshair over every app and display. Somebody drags over the part they want, and it is recorded into `file`, a new QuickTime film (`.mov`), until they stop. Escape, or a click without a drag, records nothing. Give `run` a `records` message to hear how it goes, also once a second:

```blood
if msg.kind == RECORD {
    if plasma.mac.may_record() { plasma.mac.record_area(file, 100_000_000) } else { m.explain = true }
}
if msg.kind == ALLOW { plasma.mac.ask_to_record() }
if msg.kind == END { plasma.mac.stop_recording() }
if msg.kind == RECORDS {
    match plasma.mac.recording() {
        .Going { seconds, .. } => m.seconds = seconds
        .Kept { file, full, why } => m.keep(file)
        .Failed { why } => m.said = why
        _ => {}
    }
}
```

- While it records, a red line marks the part, and a Stop Recording button floats over everything. Neither is in the film, and the line takes no clicks.
- The film has no sound, at most 15 pictures a second, and at most 1920 pixels on its longest side: about five minutes in 100 MB if everything moves all the time, and far more if not.
- It ends by itself a little before it has `most` bytes, and `full` says so. If macOS ends it, `why` says why.
- It is written as it goes. Closing the window finishes it, and an app that quits or is killed loses the last few seconds.
- The app can be hidden or put in the Dock meanwhile.
- macOS has to allow the app to record the screen. Without that `may_record()` is false: say what it is for, and let a button call `ask_to_record()`, which opens that page of System Settings. macOS may want the app opened again afterwards.

## Other helpers

| Function | Does |
|---|---|
| `plasma.mac.browse(page)` | Opens a web page in the default browser |
| `plasma.mac.copy(words)` | Puts words on the clipboard |
| `plasma.mac.app_folder()` | The app bundle's resources folder, for files bundled with it |

## Tests without the keyboard

With `PLASMA_BEHIND=1` in the environment the window opens behind all others and never takes the keyboard. `PLASMA_DO` then uses the app's own controls and menus, one step after another:

```sh
PLASMA_BEHIND=1 PLASMA_DO='type Title=Launch; choose Actions/Repeat/Every Week; date Starts=2027-03-01; choose Actions/Save; answer; say /tmp/shown.txt' target/tour-mac --show form
```

`type` fills in a field, `date` sets a date, `choose` takes a menu item, `answer` and `cancel` press an alert's buttons, `size 720x200` makes the window that big, and `edit` uses the editor, as in `edit press Bold`, with the steps of [`PLASMA_EDIT`](/testing/#without-taking-over-the-mac) but for `message`. With ` & ` between them, as in `edit key cmd+b & key cmd+z`, several are done at once, like keys that waited while the app was busy.

`say` writes to a file what the screen is, what was typed, where the keyboard is, and every menu item. A line such as `editor Notes: selected 6 11, full screen` says what is selected in an editor, in bytes, and whether it fills the window. `sidebar: shown` or `away`, and `scrolled: 0`, say whether the sidebar is there and how far the page is scrolled.

A step that can't be taken, such as a dimmed item, ends the app.

## Without a bundle

A program built with `blood build` runs as it is, which is how you develop. It shows a generic icon in the Dock, and it isn't sandboxed until it is bundled. [Shipping an app](/shipping/) covers bundles.
