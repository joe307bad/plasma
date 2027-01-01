---
title: Tables and sections
description: Tables of lines with coloured dots and words, and long pages split into parts.
---

## Tables

A table lists lines, each with a title and a note in the first column and one cell for each other column. A cell is a coloured dot or a few words.

```blood
s.body.push(.Table {
    first: "Task",
    columns: [
        plasma.Column { title: "W", about: "Written" }
        plasma.Column { title: "C", about: "Checked" }
        plasma.Column { title: "State" }
    ],
    lines: [
        plasma.Line {
            title: "Write the screen",
            note: "Task 1",
            cells: [
                .Dot { color: .Good, spoken: "done", message: .Some(plasma.Msg { kind: TOGGLE, arg: 0 }) }
                .Dot { color: .Pending, spoken: "not yet", message: .None }
                .Words { text: "Done" }
            ],
            message: plasma.Msg { kind: OPEN, arg: 0 },
        }
    ],
})
```

![The tour's table on a Mac: three tasks with dots for Written and Checked](shot:tour-table)
![The tour's table on an iPhone](shot:tour-iphone-table)

On an iPhone there is no room for columns: each line becomes a row of a list, with its dots and an arrow below its title, and pressing it does what pressing its title does on a Mac.

## Columns

A column's `title` can be short, a letter or two, so many fit. `about` says what it means in full: a Mac shows it when the pointer rests on the column's head, and VoiceOver reads it. On a Mac a column is as wide as its name and its longest words need, as long as the first keeps its room: longer words end in dots, and a tip shows them whole.

## Dots

A dot has a [colour](/tokens/#colours), the words VoiceOver says for it, and optionally a message, which makes it pressable. Colour is never the only way to tell: the audit reports a dot whose `spoken` is empty.

A `busy` dot is being worked on: an outline turns around it, 2 points away, and the dot keeps its own colour. The outline takes no room, and stands still for people who reduce motion. Say it in `spoken` too, as in `"not yet, in progress"`.

Dots can also be told apart by their looks, for what colour alone doesn't say:

- `fill` is `.Full`, `.Crossed` with a cross cut out of it, or `.Hollow`.
- `form` is `.Round`, `.Square`, or `.Half`: round on the left and square on the right, for what is both.
- `around` is the form of a `busy` dot's outline. One that isn't round doesn't turn: the gap in it runs around.

What they stand for is yours to choose. Say it in `spoken`, and somewhere on the screen.

On a Mac every dot with a message is a button. On an iPhone a line is pressed as a whole, and its dots only show how things stand. A dot with `own: true` is pressed by itself there too, for one that leads somewhere else than its line. It also speaks for itself, and the line leaves it out. It takes 44 points, the room of a finger, so use it for few; the audit reports one without a message. The tour's Checked dots are like that.

`.Pending` is the colour for what hasn't happened yet, between good and bad.

## Lines

Pressing a line's title sends its `message`. Every line needs a cell for each column; the audit reports a line with too few or too many.

An iPhone has no room for columns. It shows each line as a link: its title over two lines at most, and below it the note, with the dots at the right in the same columns on every line.

### What else a line can do

`acts` are up to three things to do with a line without going to it:

```blood
plasma.Line {
    title: "Write the screen",
    cells: [ ... ],
    message: plasma.Msg { kind: OPEN, arg: 0 },
    acts: [plasma.Act { title: "Done", on: true, message: plasma.Msg { kind: TOGGLE, arg: 0 } }],
}
```

A Mac shows them in a menu when the line is clicked with the right button, or with Control and Return from the keyboard. They are in the Actions menu too. On an iPhone, dragging the line to the left uncovers them; letting go early, or tapping elsewhere, puts it back. VoiceOver offers them as the line's actions. One that is `on` has a check mark.

They are out of sight, so say somewhere that they are there, or offer the same another way.

## Sections

Sections split a long page into parts. A Mac lists the parts down the side of the content and shows the chosen one beside them; an iPhone puts them above, as segments when there are two to four, and as one line of links that slides sideways when there are more.

```blood
let parts: Vec<plasma.Part> = []
for i in 0..names.len() { parts.push(plasma.Part { title: names[i].clone(), message: plasma.Msg { kind: PART, arg: i } }) }
s.body.push(.Sections { items: parts, chosen: m.part, body: [ ... ] })
```

![The tour's sections on a Mac: parts down the side](shot:tour-sections)
![The tour's sections on an iPhone: parts as segments](shot:tour-iphone-sections)

`body` is what the chosen part shows. Only the chosen part is drawn, so the others cost nothing. The audit reports sections with no parts, a part without a name, or `chosen` past the end.

Garden uses sections for each use case: Details, Scenario, Tickets, Dependencies, Setup Tasks, Verification Tasks and Results.
