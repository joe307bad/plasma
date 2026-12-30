---
title: Navigation
description: Places in the sidebar, choices above it, a sort order, main views, links, and Back and Forward.
---

## Places

Places are destinations, listed in the sidebar on a Mac and an iPad, and as the first screen's list on an iPhone.

```blood
s.places.push(plasma.Place { title: "Vessel", symbol: .Container, message: plasma.Msg { kind: SHOW, arg: 0 } })
s.places.push(plasma.Place { title: "Isolation", symbol: .Circle, message: plasma.Msg { kind: SHOW, arg: 1 }, level: 1 })
s.selected = m.place
```

| Field | Default | Meaning |
|---|---|---|
| `title` | | Its name |
| `symbol` | | Its picture |
| `message` | | What choosing it sends. It should select, never act |
| `level` | `0` | `1` and `2` sit under the place before them |
| `color` | `.Accent` | The colour of its symbol, such as `.Good` for something that passed |
| `spoken` | `.Decorative` | What the symbol means, when its colour means something |
| `detail` | `""` | A short note after its name |

Places nest one level at a time, three at most; the audit reports anything else. An iPhone lists only level 0, and the deeper places are reached through links on the screens themselves.

## Choices

A choice is a pop-up menu above the sidebar that narrows what it lists, such as which project:

```blood
s.choices.push(plasma.Choice {
    label: "Application",
    picks: [
        plasma.Pick { title: "Plasma", symbol: .Cube, message: plasma.Msg { kind: APP, arg: 0 } }
        plasma.Pick { title: "Garden", symbol: .Leaf, message: plasma.Msg { kind: APP, arg: 1 } }
    ],
    chosen: m.app,
    open: .Some(plasma.Msg { kind: OPEN_APP, arg: m.app }),
    opened: m.showing_app,
})
```

`label` is what VoiceOver reads. `open`, when set, puts a dot beside the menu on a Mac that leads to the chosen pick's own screen, and `opened` fills that dot while that screen shows. With choices, `selected` may point past the places, when what shows is a choice's own screen.

An iPhone has no sidebar. It lists the first choice's picks as its first screen, and an iPad lists the same in its sidebar.

## Sort order

```blood
s.order = .Some(plasma.Order {
    by: plasma.Choice { label: "Sort By", picks: [ ... ], chosen: m.sort },
    rising: m.rising,
    flip: plasma.Msg { kind: FLIP },
})
```

A Mac shows the order small, under the choices: the pick's name with a caret for which way. Choosing the chosen pick again sends `flip`.

## Main views

An app with two to five main views gives every screen the same `tabs`, and each its own `tab`:

```blood
s.tabs = [
    plasma.Tab { title: "Apps", symbol: .Cube, message: plasma.Msg { kind: VIEW, arg: 0 } }
    plasma.Tab { title: "Track", symbol: .Ticket, message: plasma.Msg { kind: VIEW, arg: 1 } }
    plasma.Tab { title: "Queues", symbol: .Desktop, message: plasma.Msg { kind: VIEW, arg: 2 } }
]
s.tab = m.view
```

They are a switch in the toolbar on a Mac, a tab bar on an iPhone and tabs at the top on an iPad. A tab's title is one word. The audit reports one tab, or more than five.

Pressing the tab that is showing sends its message again, so a page deeper in that view leads back to its first one. An iPhone's tab bar does so by itself.

A `compact: true` tab shows only its symbol in the Mac's switch, such as a gear for Settings or people for a team. Its title is still its tooltip and what VoiceOver says, and an iPhone's tab bar shows both.

Any of them may have places. A Mac and an iPad show them in the sidebar while that view is showing. An iPhone lists them on the view's first screen; `plasma.phone.list_view(table)` says which view a chosen row belongs to.

## Links

`.Link` views lead to more about what they name. They are the only way deeper on an iPhone, so a screen that lists things should link to each:

```blood
for i in 0..m.apps.len() {
    s.body.push(.Link { title: m.apps[i].name.clone(), note: "", symbol: .Cube, color: .Accent, spoken: .Decorative, message: plasma.Msg { kind: OPEN, arg: i } })
}
```

## Back and Forward

A Mac's toolbar always has Back and Forward. The app keeps its own history and says where each leads:

```blood
if m.history.len() > 0 { s.back = .Some(plasma.Msg { kind: BACK }) }
if m.ahead.len() > 0 { s.forward = .Some(plasma.Msg { kind: FORWARD }) }
```

One with nowhere to go is dimmed. An iPhone knows by itself: every screen entered is pushed on a navigation stack, with the usual back button and swipe.

## Opening at a place

Apps usually take a path, such as `--show table` on a Mac or `-PlasmaOpen table` on an iPhone, and open there. The tour's `Model.go(path)` does it by name. Tests and screenshots rely on it.
