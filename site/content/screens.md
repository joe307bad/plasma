---
title: Screens
description: The parts of a plasma.Screen, from its title and main action to its sidebar, toolbar and body.
---

## Making one

```blood
let s = plasma.Screen.new("Tasks", plasma.Primary.none())
```

`Screen.new` takes a title, which can't be empty, and the screen's main action. Everything else is a field with a default, set afterwards.

## The main action

A `Primary` is linear: once made, it must be given to exactly one screen. That turns two of Apple's rules into compile errors.

```blood
plasma.Primary.action(plasma.Button.new("Run", plasma.Msg { kind: RUN }))   // one main action
plasma.Primary.none()                                                       // this screen has none
```

Making two `Primary` values and using one is refused, because the other is never used. Calling `Screen.new` with no `Primary` at all is refused too. On a Mac the main action is the prominent button at the trailing end of the toolbar. `s.primary()` returns it, for tests.

## Fields

| Field | Type | What it is |
|---|---|---|
| `title` | `str` | The window's or navigation bar's title |
| `subtitle` | `str` | A line under the title |
| `title_in_bar` | `bool` | On an iPhone, a main view's title and subtitle stand in line with the bar's buttons, not below them. Keep them short |
| `title_in_page` | `bool` | On an iPhone, the title is the page's first line, whole, and the bar has only the subtitle. For titles that people write |
| `at` | `str` | Which page of the app this is, such as `orders/12`. With it, Back and Forward on a Mac return to where the reader had scrolled to. What follows a `#` is a part of the same page |
| `tabs`, `tab` | `Vec<Tab>`, `u64` | The app's [main views](/navigation/#main-views), and which one this screen belongs to |
| `back`, `forward` | `Option<Msg>` | Where Back and Forward lead on a Mac |
| `follow` | `Option<Msg>` | Sent every two seconds on a Mac while this screen shows |
| `choices` | `Vec<Choice>` | Pop-up menus above the sidebar |
| `order` | `Option<Order>` | How the sidebar's places are sorted |
| `places`, `selected` | `Vec<Place>`, `u64` | The sidebar, and which place is open |
| `tools` | `Vec<Button>` | Other toolbar buttons, five at most |
| `body` | `Vec<View>` | The content, from top to bottom |
| `draft` | `u64` | Another number starts what is typed in the fields afresh: see [Fields and editors](/views/#fields-and-editors) |
| `sheet` | `Option<Sheet>` | Asks for a few things over the screen: see [Sheets](/views/#sheets) |
| `alert` | `Option<Alert>` | Asks or tells one thing: see [Alerts](/views/#alerts) |

## The body

`body` is a list of [views](/views/), drawn from top to bottom in a scrolling column:

```blood
s.body.push(plasma.text("Three tasks left", .Headline))
s.body.push(.Group { title: "Today", items: [plasma.note("Nothing due")] })
```

A screen without places or choices has no sidebar, and its content fills the window.

## Toolbar buttons

`tools` holds buttons that act on the whole screen, such as Refresh. Each is usually an icon button, and its title is still required: a Mac shows it when the pointer rests on the button, and VoiceOver reads it.

```blood
s.tools.push(plasma.Button.icon(.Refresh, "Refresh", plasma.Msg { kind: REFRESH }))
```

The audit reports more than five.

## Things that change by themselves

A screen showing something that changes outside the app, such as a test that is running, sets `follow`. On a Mac the message is sent every two seconds while that screen is open, and `on` can read the world again:

```blood
if m.running { s.follow = .Some(plasma.Msg { kind: TICK }) }
```

Screens with no `follow` wait for the person and use no time at all.

## Several screens

A Plasma app has one window and one screen at a time. Moving between screens is changing the model: a place, a link or a tab sends a message, `on` records where the person is, and `draw` returns that screen. [Navigation](/navigation/) covers places, links, choices, tabs and Back and Forward.
