---
title: Views
description: Every kind of content a screen can hold, with an example of each.
---

`plasma.View` is an enum. Each case is one kind of content, and none takes a colour value, a font size, a frame or a glass effect.

## Text

```blood
.Text { text: "Ready", style: .Headline, color: .Label }
plasma.text("Ready", .Headline)   // the same, in the label colour
plasma.note("Last run 2 minutes ago")   // Callout, in the secondary colour
```

`style` is a [text style](/tokens/#text-styles) and `color` a [colour](/tokens/#colours). The audit reports empty text.

## Markdown

```blood
plasma.markdown("## Steps\n\n1. Write it\n2. Test it\n\nThen ship it.")
```

`plasma.markdown` turns Markdown into views: headings, paragraphs, nested, numbered and check lists, quotes, code blocks, tables, pictures and lines, with bold, italic, crossed out, code and links in them. Links open in the browser, and only `https`, `http` and `mailto` ones are links. A paragraph or a list item goes on over the next lines, indented or not, until a blank line, a heading or another item.

Plasma fetches nothing itself. `plasma.pictures_in(md)` lists the addresses of a text's pictures, and `plasma.markdown_with(md, pictures)` shows those that are on this device, given as `(address, file)`. The others are links.

The views it makes, `.Rich`, `.Item`, `.Code`, `.Quoted` and `.Grid`, can be used on their own too.

## Images

```blood
.Image { symbol: .Check, color: .Good, spoken: .Says { text: "Passed" } }
.Image { symbol: .Leaf, color: .Accent, spoken: .Decorative }
```

`spoken` is required. It says what VoiceOver reads, or that the picture is only decoration. Leaving it out doesn't compile.

## Rows and columns

```blood
.Row { space: .Regular, items: [plasma.text("Status", .Body), .Gap, plasma.note("Green")] }
.Column { space: .Snug, items: [plasma.text("Title", .Headline), plasma.note("Detail")] }
```

`space` is a [spacing token](/tokens/#spacing). `.Gap` takes the room left over in a row, pushing what follows it to the end. `.Divider` draws a line.

## Groups

```blood
.Group { title: "Speed", items: [ ... ] }
```

A titled box of related things. The audit reports an empty one.

## Meters

```blood
.Meter { label: "Launch", value: 590.0, most: 1012.0, reads: "590 ms", color: .Good }
```

A quantity as a bar. `reads` is the value in words, which is what VoiceOver says and what the reader sees beside the bar, so length and colour are never the only way to tell. The audit reports a value outside `0` to `most`.

## Buttons in the content

```blood
.Press { button: plasma.Button.new("Run Again", plasma.Msg { kind: RUN }) }
```

[Buttons](/buttons/) covers the kinds of button.

## Links

```blood
.Link { title: "Plasma", note: "22 use cases", symbol: .Cube, color: .Accent, spoken: .Decorative, message: plasma.Msg { kind: OPEN, arg: 0 } }
```

A row that leads to more about what it names, with a chevron. It is how an iPhone reaches deeper screens, and how a Mac page points at another one.

## Fields and editors

```blood
.Field { label: "Title", value: e.title.clone(), hint: "Launch party", kind: .Words }
.Field { label: "Email", value: e.email.clone(), hint: "ada@example.com", kind: .Email }
.Editor { label: "Notes", value: e.notes.clone() }
.Editor { label: "Criteria", value: m.criteria.clone(), name: "criteria", draft: .Some(plasma.Msg { kind: DRAFT }) }
```

A field is one line; an editor is several, in Markdown. A screen can have any number of them, each with its own name. `kind` says what is typed, which decides an iPhone's keyboard and what the system offers to fill in: `.Words`, `.Name`, `.Email`, `.Web` for addresses and code, which is the default, or `.Secret`, which hides it.

What a field holds is read by its name when something is pressed: on a Mac with `plasma.mac.typed_in("Title")`, on an iPhone with `plasma.phone.typed_in(this, "Title")`. The tour says which fields a message needs, and reads them where it is drawn:

```blood
for name in tour.reads(msg) { tour.give(mut m, name, plasma.mac.typed_in(name)) }
tour.on(mut m, msg)
```

What somebody typed stays while the rest of the screen changes, such as when a switch is turned. Two things end that:

- **The app reads the field.** From then on the text is the app's to keep: drawn again, the field shows the `value` it is given. So keep what you read in the model, also when it isn't right yet.
- **The app gives it something else**: another `value`, or for the whole screen another `draft` number, which starts every field afresh. The tour's Clear button does that.

![The tour's form on a Mac](shot:tour-form)
![The same form on an iPhone](shot:tour-iphone-form)

## The editor

The editor is a port of [EasyMDE](https://github.com/ionaru/easy-markdown-editor) to Apple's own text views: its toolbar, its keys on a Mac, text that looks like what it says while its signs stay visible, lists that go on by themselves, a preview, side by side, full screen, and a line that counts lines and words. Its rules are plain functions in [`core/edit.blood`](https://github.com/joe307bad/plasma/blob/main/core/edit.blood), such as `plasma.act(written, .Bold)`.

- `name` says what is being written, when that is something the app keeps as it is typed. While it stays the same, drawing the screen again keeps what was typed, the cursor and what can be undone; `value` is what it began with. Give each text its own name. Without one the editor is like any other field. In a sheet on a Mac it can't fill the window, and the sheet is wider for it.
- `draft` is sent each time there is something new to keep. Read it with `typed()`, store it, and say so with `autosaved()`, which puts the time below the editor. On a Mac the screen isn't drawn again for it.
- With `fills`, an editor that stands on a screen by itself takes all the room the rest of the page leaves. What comes after it stays in sight at the bottom, on an iPhone above the keyboard. One thing at most fills a screen.
- `Button.new("Save", m).once_typed("notes", saved)` can be pressed only while the editor called `notes` holds something else than `saved`. It follows every key without drawing the screen again.
- An editor nobody has typed in shows a new `value` at once. What somebody typed stays.

```blood
if msg.kind == tour.DRAFT { m.notes = plasma.mac.typed(); plasma.mac.autosaved(); return }
```

## Menus and dates

```blood
.Menu { label: "Repeat", options: ["Never", "Every Day", "Every Week"], chosen: e.repeat, message: plasma.Msg { kind: REPEAT } }
.Date { label: "Ends", value: plasma.Day.from_number(e.ends), least: .Some(starts), message: plasma.Msg { kind: ENDS } }
```

A menu is for one of any number of options; for up to five short ones, segments show them all at once. Choosing sends the option's number as `arg`. A date is a day without a time, from the system's calendar or typed. It sends the day's number, which `plasma.Day.from_number` turns back into a `Day`; `least` and `most` keep it in a range.

`Day.new(2027, 1, 15)` is a day, and a day that doesn't exist is refused. `parts()` gives its year, month and day, and `iso()` and `Day.from_iso` write and read `2027-01-15`.

## Sheets

```blood
if m.inviting {
    s.sheet = .Some(plasma.Sheet.new("Add Guest", [
        plasma.View.Field { label: "Name", value: "", hint: "Ada Lovelace", kind: .Name }
        plasma.View.Menu { label: "Comes as", options: roles, chosen: m.role, message: plasma.Msg { kind: ROLE } }
    ], plasma.Button.new("Add", plasma.Msg { kind: INVITED }), plasma.Msg { kind: NOT_NOW }))
}
```

A screen's `sheet` asks for a few things before the app goes on. It takes a title, what it asks, the button that goes on, and what Cancel sends: a sheet without a way out doesn't compile. It is up for as long as the screen has it, so the app takes it away when one of the two messages arrives. Its fields are read like any others.

![A sheet in the tour on a Mac](shot:tour-sheet)
![The same sheet on an iPhone](shot:tour-iphone-sheet)

## Alerts

```blood
s.alert = .Some(plasma.Alert.tells("The event needs a title", "Everyone who is invited sees it.", plasma.Msg { kind: UNDERSTOOD }))
s.alert = .Some(plasma.Alert.asks("Save without guests?", "You can add guests later.", plasma.Button.new("Save", plasma.Msg { kind: SAVE_ANYWAY }), plasma.Msg { kind: UNDERSTOOD }))
```

`Alert.tells` has only OK. `Alert.asks` has a button that goes on, and Cancel. Either stands over the screen and its sheet until it is answered. For what can't be undone, use [`Button.destructive`](/buttons/), which asks by itself.

## Links and Fold

```blood
.Links { label: "Sort", items: [
    plasma.Toggle { title: "Name", on: true, caret: .Some(true), message: plasma.Msg { kind: SORT, arg: 0 } }
    plasma.Toggle { title: "Only Left", on: m.left, apart: true, message: plasma.Msg { kind: LEFT, arg: 1 } }
], find: .Some(plasma.Find { label: "Find Tasks", value: m.find.clone(), message: plasma.Msg { kind: FIND }, reads: "3 found" }) }
.Fold { title: "Tasks", note: "3 left", open: m.open, message: plasma.Msg { kind: OPEN }, items: [table] }
```

`Links` is one line of words that narrow or sort what is below, plain like links. Any number may be on. `caret` marks the sort in use and which way it runs, and `apart` starts another kind of choice. An iPhone slides the line sideways when it doesn't fit. `find` adds a small field that narrows what is below while somebody types: whenever its words change, also when its button or Escape clears it, `message` is sent. Read them with `typed_in("Find Tasks")` and give them back as `value`. The cursor stays where it is when the screen is drawn again, Command-F leads there on a Mac, and VoiceOver says `reads` after each change. `Fold` is a group that opens and closes when its title is pressed; the app keeps which.

## Switches, segments, sliders and steppers

```blood
.Switch { label: "Remind me", on: m.remind, message: plasma.Msg { kind: REMIND } }
.Segments { label: "Show", options: ["All", "Left", "Done"], chosen: m.filter, message: plasma.Msg { kind: FILTER } }
.Slider { label: "Goal", value: m.goal, least: 5, most: 20, reads: "${m.goal} presses", message: plasma.Msg { kind: GOAL } }
.Stepper { label: "Every", value: m.every, least: 1, most: 12, reads: "${m.every} hours", message: plasma.Msg { kind: EVERY } }
```

Controls that hold a value. Changing one sends its message with the new value as `arg`: `1` or `0` for a switch, the chosen option's number for segments, and the number itself for a slider or a stepper. The app keeps the value in its model and draws it again, like everything else:

```blood
REMIND => m.remind = msg.arg == 1
FILTER => m.filter = msg.arg
GOAL => m.goal = msg.arg
```

A Mac draws them with `NSSwitch`, `NSSegmentedControl`, `NSSlider` (with a tick for each whole number on a short scale) and `NSStepper`; an iPhone with `UISwitch`, `UISegmentedControl`, `UISlider` and `UIStepper`. A switch or a stepper sits at the end of a line with its name at the start, as in Settings. A slider sends its value once it is let go.

![The tour's Settings on a Mac: switches, a stepper and a slider](shot:tour-settings)
![The tour's Settings on an iPhone](shot:tour-iphone-settings)

`label` is what VoiceOver reads, and a slider and a stepper also say what they `reads`. The audit reports a control without a name, segments with fewer than two or more than five options, and a value outside `least` to `most`.

## Steps

```blood
.Steps { items: [
    plasma.Step { title: "Written", symbol: .Check, color: .Good, state: "done" }
    plasma.Step { title: "Shipped", symbol: .Circle, color: .Secondary, state: "next" }
] }
```

Stages something goes through, side by side where there is room. Each has a name and a state in words. One to eight of them.

## Pictures and video

```blood
.Picture { file: "/path/to/shot.png", spoken: .Says { text: "The sidebar in dark mode" } }
.Video { file: "/path/to/run.mp4", spoken: .Says { text: "A test run" } }
.Clip { file: "/path/to/drag.gif", spoken: .Says { text: "A ticket is dragged to Done" } }
.Photos { items: [
    plasma.Photo { file: "/path/to/one.png", says: "The list" }
    plasma.Photo { file: "/path/to/two.png", says: "After a search" }
] }
```

A picture or video from a file on the device, scaled to fit. A video plays with the system's own controls when pressed: in the page on a Mac, over the whole screen on an iPhone, where it is a button. An iPhone can't play WebM, and says to watch it on a Mac. Without the file yet, the view says so in words.

On a Mac a video has two buttons below it: one fills the window with it, the other the whole screen. It plays on from where it was, and Escape or Close leads back one step. It also plays on when the app draws the same page again.

A `Clip` is a short GIF that plays again and again without a sound, with a button below it that pauses it and plays it on. For somebody who asked for less motion it stands still until they press Play. VoiceOver reads what it shows, not that it moves. Use a `Video` for anything longer than some seconds: only that one can be wound back.

`Photos` are small pictures side by side, in order, on as many lines as the page needs. Pressing one shows it as large as the window or the iPhone's screen has room for, with what it says and which one it is, such as 3 of 7. On a Mac the arrow keys and two buttons lead to the picture before and after; on an iPhone a swipe does. Afterwards the page is where it was. The app gets no message for any of this. In a sheet they stand below each other, and don't open.

A Mac program that isn't bundled has no resources folder; the tour's pictures are then beside it, in `records`.

![A large JPEG and a small PNG in the tour](shot:tour-pictures)

## Lists

```blood
let items: Vec<plasma.Item> = [plasma.Item { title: plant_name(i), note: "No. ${i + 1}", message: plasma.Msg { kind: PLANT, arg: i } } for i in 0..10000]
s.body.push(.List { label: "Plants", hint: "Search Plants", items, chosen: m.plant })
```

A long list, with a search over it. Only the lines in sight are built, so 10,000 scroll as ten do. Searching finds the lines that have the words in their title or note, whatever their case and accents, without the app doing anything; an empty `hint` leaves the search out. Choosing a line sends its message, and `chosen` is the line that is marked.

A list scrolls by itself and fills the rest of the page, so it comes last on its screen, and there is one at most. It keeps its place and its search when the screen is drawn again. A Mac draws it with `NSTableView` and `NSSearchField`, an iPhone with `UITableView` and `UISearchController`. For a few lines with columns to compare, use a [table](/tables/).

![Ten thousand plants on a Mac](shot:tour-list)
![The same list on an iPhone](shot:tour-iphone-list)

## Drawings

```blood
.Drawing { spoken: .Says { text: "Kilometres walked: 4 on Monday, 7 on Tuesday" }, shapes: [
    .Box { at: plasma.Point { x: 0.1, y: 0.6 }, wide: 0.2, high: 0.3, color: .Accent }
    .Line { points: [plasma.Point { x: 0.0, y: 0.9 }, plasma.Point { x: 1.0, y: 0.9 }], thick: 1.0, color: .Secondary }
    .Words { text: "Mon", at: plasma.Point { x: 0.2, y: 0.95 }, color: .Secondary }
] }
```

Something of the app's own, such as a chart. It is made of lines, filled areas, boxes, dots and words. Places and sizes are parts of the drawing, from 0 to 1, with `y` from the top, so it fits any width. Colours are the same [tokens](/tokens/#colours) as everywhere, and change with Dark Mode.

`spoken` says what the drawing shows, as VoiceOver can't read shapes. The audit reports a shape that leaves the frame. On an iPhone the words stop growing at the largest ordinary text size, where they would run into each other, so say in `spoken` or in text what matters.

### Dots that differ in more than colour

Not everybody tells green from red. Where dots mean different things, give them another `fill`, or the `form` `.Square`, as well as another colour:

```blood
.Dot { at: plasma.Point { x: 0.5, y: 0.2 }, size: 13.0, color: .Bad, fill: .Crossed, form: .Square }
```

### Limits beside a drawing

```blood
.Drawing { shapes, spoken, limits: [
    plasma.Limit { label: "At Least", value: m.low, most: 12, reads: "${m.low} km", message: plasma.Msg { kind: LOW }, side: .Leading }
    plasma.Limit { label: "At Most", value: m.far, most: 12, reads: "${m.far} km", message: plasma.Msg { kind: FAR } }
] }
```

A `Limit` is a value that a person moves up and down beside the drawing, such as the range in which a result is fine. It is the system's own slider, upright and as high as the drawing. At `value` its knob is as high as `y` 1 - value / most in the drawing, so draw what belongs to it there. Letting go sends `message` with the new value as `arg`; keep one limit from passing another when you take it. VoiceOver reads `label` with `reads`, and a Mac's Actions menu has Increase and Decrease for each. For a number that has to be exact, offer a [field](#fields-and-editors) too.

![Charts the tour draws itself, on a Mac](shot:tour-drawing)
![The same on an iPhone](shot:tour-iphone-drawing)

## Progress and slow work

```blood
.Progress { label: "Counting", part: .Some(0.32), reads: "32%, 270000 found" }
s.work = .Some(plasma.Msg { kind: WORK, arg: m.runs })
```

`Progress` is how far something is, from 0 to 1, or `.None` when that isn't known, which shows a spinner. When only that has changed, Plasma moves the bar and leaves the rest of the screen alone.

A screen's `work` asks for slow work. Plasma runs it once on another thread, so the screen goes on answering, and tells it to stop when the screen's `work` is something else or `.None`. Keep asking for it on every screen where it should go on. The audit reports a screen whose work shows neither progress, nor a live dot, nor a toast. [Mac](/mac/#slow-work) and [iPhone](/iphone/#slow-work) show how an app hands Plasma its work.

![Counting primes while the rest of the screen answers](shot:tour-waiting)
![The same on an iPhone](shot:tour-iphone-waiting)

## Something happening now

```blood
s.live = .Some(plasma.Live { title: "Tests Running", message: plasma.Msg { kind: RUN } })
```

A screen's `live` is for what goes on by itself, such as a test run. A small dot sits beside the app's main views on a Mac, and in the top bar on an iPhone. It is green, and rings ripple from its edge; with `on: false` it is grey and still, for when nothing is happening. Pressing it sends `message`, which leads to what is happening, or to what last did. For people who reduce motion there are no rings.

## Toasts

A screen's `toast` floats over the bottom of the window, in Liquid Glass, about work the app is doing, such as talking to a server. It isn't part of the body, so it stays where it is when the page under it changes. Its three states each come with what makes it go away:

```blood
s.toast = match m.sync {
    .Running => .Some(.Working { text: "Syncing with the team", start: plasma.Msg { kind: SYNC_NOW } })
    .Finished => .Some(.Done { text: "Synced", hide: plasma.Msg { kind: HIDE } })
    .Broke => .Some(.Failed { text: "Couldn't sync: the hub didn't answer", dismiss: plasma.Msg { kind: HIDE } })
    _ => .None
}
```

- **Working** has a spinner. Plasma sends `start` once the toast is on screen, so the work begins with it already showing, and the app answers with `Done` or `Failed`.
- **Done** has a check mark, and Plasma sends `hide` three seconds later.
- **Failed** has a cross and a Dismiss button, which sends `dismiss`. It stays until it is pressed.

A failure that can't be dismissed, or a success that never goes, can't be written. A toast is one short sentence. The tour's table syncs, pretending, with the button in its toolbar; the second time it fails:

![A failed sync in the tour on a Mac](shot:tour-toast)
![The same on an iPhone, above the tab bar](shot:tour-iphone-toast)

## Tables and sections

Tables of lines with coloured dots, and pages split into parts, have a page of their own: [Tables and sections](/tables/).

## Nesting

Views nest: groups, rows, columns and sections hold other views. The audit reports content more than six levels deep, which is too deep to read.
