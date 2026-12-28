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

`plasma.markdown` turns Markdown into views: `#` headings, `-`, `*` and `1.` lists, and paragraphs. Emphasis and code marks are dropped, as the words are what matter. It is useful for text that people write, such as acceptance criteria.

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
.Field { label: "Your Name", value: m.name.clone(), hint: "Ada" }
.Editor { label: "Acceptance Criteria", value: m.criteria.clone() }
```

A field is one line; an editor is several, such as Markdown. A screen has one of either at most. What it holds is read when something is pressed: on a Mac with `plasma.mac.typed()`, on an iPhone with `plasma.phone.typed(this)`. The tour reads it like this:

```blood
if msg.kind == tour.GREET { tour.greet(mut m, plasma.mac.typed()); return }
```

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
```

A picture or video from a file on the device, scaled to fit. A video plays with the system's own controls when pressed. Without the file yet, the view says so in words.

## Tables and sections

Tables of lines with coloured dots, and pages split into parts, have a page of their own: [Tables and sections](/tables/).

## Nesting

Views nest: groups, rows, columns and sections hold other views. The audit reports content more than six levels deep, which is too deep to read.
