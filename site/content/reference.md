---
title: API reference
description: Every public type and function in plasma, plasma.mac and plasma.phone.
---

## plasma

The description of a screen. `caps: []`, no FFI.

### Screen

```blood
pub struct Screen {
    pub title: str
    pub subtitle: str = ""
    pub title_in_bar: bool = false
    pub title_in_page: bool = false
    pub at: str = ""
    pub tabs: Vec<Tab> = []
    pub tab: u64 = 0
    pub back: Option<Msg> = .None
    pub forward: Option<Msg> = .None
    pub follow: Option<Msg> = .None
    pub choices: Vec<Choice> = []
    pub order: Option<Order> = .None
    pub places: Vec<Place> = []
    pub selected: u64 = 0
    pub tools: Vec<Button> = []
    pub body: Vec<View> = []
    pub draft: u64 = 0
    pub toast: Option<Toast> = .None
    pub work: Option<Msg> = .None            // slow work, beside the screen
    pub sheet: Option<Sheet> = .None
    pub alert: Option<Alert> = .None
    pub language: Language = Language.english()   // see For everyone
    pub live: Option<Live> = .None           // struct Live { title: str, message: Msg, on: bool = true }
}
```

| Function | Returns |
|---|---|
| `Screen.new(title, move primary: Primary)` | A screen. `title` can't be empty |
| `s.primary()` | The main action: none or one button |
| `s.list_at()` | Where in the body its list is |
| `s.progress()` | Every `Progress` it shows |
| `s.still()` | The screen without how far its progress is |

### Primary

A linear value: once made it must be given to exactly one screen.

| Function | Returns |
|---|---|
| `Primary.action(move b: Button)` | A main action |
| `Primary.none()` | No main action |

### Button

| Function | Returns |
|---|---|
| `Button.new(title, message)` | An ordinary button |
| `Button.icon(symbol, title, message)` | A button with a symbol |
| `Button.destructive(title, message, move confirm)` | A button that asks first |
| `b.enabled_if(yes: bool)` | The same button, on or off |
| `b.once_typed(editor: str, was: str)` | The same button, which can be pressed only while that editor holds something else than `was` |
| `b.title()`, `b.symbol()`, `b.message()`, `b.confirmation()`, `b.is_enabled()` | Its parts |

### Confirmation

| Function | Returns |
|---|---|
| `Confirmation.new(question, detail, confirm)` | The question asked before a destructive action. `question` and `confirm` can't be empty |
| `c.parts()` | `(question, detail, confirm)` |

### Msg

```blood
pub struct Msg { pub kind: u32, pub arg: u64 = 0 }
```

### View

```blood
pub enum View {
    Text { text: str, style: TextStyle, color: Color }
    Image { symbol: Symbol, color: Color, spoken: Spoken }
    Row { items: Vec<View>, space: Space }
    Column { items: Vec<View>, space: Space }
    Group { title: str, items: Vec<View> }
    Meter { label: str, value: f64, most: f64, reads: str, color: Color }
    Press { button: Button }
    Field { label: str, value: str, hint: str, kind: Typing = .Web }
    Link { title: str, note: str, symbol: Symbol, color: Color, spoken: Spoken, message: Msg }
    Steps { items: Vec<Step> }
    Picture { file: str, spoken: Spoken }
    Video { file: str, spoken: Spoken }
    Clip { file: str, spoken: Spoken }
    Photos { items: Vec<Photo> }
    Table { first: str, columns: Vec<Column>, lines: Vec<Line> }
    Sections { items: Vec<Part>, chosen: u64, body: Vec<View> }
    Editor { label: str, value: str, name: str = "", draft: Option<Msg> = .None, pictures: Vec<(str, str)> = [], fills: bool = false }
    Rich { words: Vec<Words>, style: TextStyle, color: Color }
    Item { level: u64, mark: Sign, words: Vec<Words> }
    Code { text: str }
    Quoted { items: Vec<View> }
    Grid { head: Vec<Vec<Words>>, rows: Vec<Vec<Vec<Words>>> }
    Switch { label: str, on: bool, message: Msg }
    Segments { label: str, options: Vec<str>, chosen: u64, message: Msg }
    Menu { label: str, options: Vec<str>, chosen: u64, message: Msg }
    Date { label: str, value: Day, message: Msg, least: Option<Day> = .None, most: Option<Day> = .None }
    Slider { label: str, value: u64, least: u64, most: u64, reads: str, message: Msg }
    Stepper { label: str, value: u64, least: u64, most: u64, reads: str, message: Msg }
    Links { label: str, items: Vec<Toggle>, find: Option<Find> = .None }
    Fold { title: str, note: str, open: bool, message: Msg, items: Vec<View> }
    List { label: str, hint: str, items: Vec<Item>, chosen: Option<u64> }
    Drawing { shapes: Vec<Shape>, spoken: Spoken, limits: Vec<Limit> = [] }
    Progress { label: str, part: Option<f64>, reads: str }
    Divider
    Gap
}
pub struct Words { pub text: str, pub bold: bool = false, pub italic: bool = false, pub strike: bool = false, pub code: bool = false, pub link: str = "" }
pub enum Sign { Bullet, Number { n: u64 }, Box { done: bool } }
pub struct Toggle { title: str, on: bool, message: Msg, caret: Option<bool> = .None, apart: bool = false }
pub enum Typing { Words, Name, Email, Web, Secret }
```

| Function | Returns |
|---|---|
| `plasma.text(words, style)` | `.Text` in the label colour |
| `plasma.note(words)` | `.Text` in `.Callout` and `.Secondary` |
| `plasma.markdown(md)` | Markdown as a column of views |
| `plasma.markdown_with(md, pictures)` | The same, with its pictures: `(address, file)` for each that is on this device |
| `plasma.pictures_in(md)` | The `https` addresses of a text's pictures |

### Sheet, Alert and Day

| Function | Returns |
|---|---|
| `Sheet.new(title, move body, move confirm: Button, cancel: Msg)` | A sheet. `title` can't be empty |
| `Alert.asks(question, detail, move confirm: Button, cancel: Msg)` | A question with a button that goes on, and Cancel |
| `Alert.tells(what, detail, done: Msg)` | Something to know, with OK |
| `Day.new(year, month, day)` | A day from 1600 to 9999. One that doesn't exist is refused |
| `Day.from_number(n)`, `d.number()` | The day a `Date`'s message says, and back |
| `Day.of_moment(seconds)` | The day that a moment falls on, in seconds since 1970 |
| `Day.from_iso(text)`, `d.iso()` | From and to `2027-01-15` |
| `d.parts()` | `(year, month, day)` |

### Commands

```blood
pub fn commands(s: Screen) -> Vec<Command>
pub enum Does { Sends { message: Msg, confirm: Option<Confirmation> }, Goes { label: str }, Opens, Browses { address: str } }
pub struct Command { pub title: str, pub act: Does, pub key: str = "", pub on: bool = false, pub enabled: bool = true, pub inside: Vec<Command> = [] }
```

A Mac's menus for a screen, which `plasma.mac` puts in the menu bar. See [Mac](/mac/#menus).

### The smaller types

```blood
pub enum Spoken { Says { text: str }, Decorative }
pub struct Place { pub title: str, pub symbol: Symbol, pub message: Msg, pub level: u64 = 0, pub color: Color = .Accent, pub spoken: Spoken = .Decorative, pub detail: str = "" }
pub struct Tab { pub title: str, pub symbol: Symbol, pub message: Msg, pub compact: bool = false }
pub enum Toast { Working { text: str, start: Msg }, Done { text: str, hide: Msg }, Failed { text: str, dismiss: Msg } }
pub struct Pick { pub title: str, pub symbol: Symbol, pub message: Msg }
pub struct Choice { pub label: str, pub picks: Vec<Pick>, pub chosen: u64 = 0, pub open: Option<Msg> = .None, pub opened: bool = false }
pub struct Order { pub by: Choice, pub rising: bool, pub flip: Msg }
pub struct Part { pub title: str, pub message: Msg }
pub struct Column { pub title: str, pub about: str = "" }
pub enum Cell { Dot { color: Color, spoken: str, message: Option<Msg>, busy: bool = false, own: bool = false }, Words { text: str } }
pub struct Line { pub title: str, pub note: str = "", pub cells: Vec<Cell>, pub message: Msg, pub acts: Vec<Act> = [] }
pub struct Act { pub title: str, pub message: Msg, pub on: bool = false }
pub struct Item { pub title: str, pub note: str = "", pub message: Msg }
pub struct Point { pub x: f64, pub y: f64 }
pub enum Shape { Line { points: Vec<Point>, thick: f64, color: Color }, Area { points: Vec<Point>, color: Color }, Box { at: Point, wide: f64, high: f64, color: Color }, Dot { at: Point, size: f64, color: Color, fill: Fill = .Full, form: Form = .Round }, Words { text: str, at: Point, color: Color } }
pub struct Limit { pub label: str, pub value: u64, pub most: u64, pub reads: str, pub message: Msg, pub side: Side = .Trailing }
pub enum Side { Leading, Trailing }
pub enum Fill { Full, Crossed, Hollow }
pub enum Form { Round, Square, Half }
pub struct Step { pub title: str, pub symbol: Symbol, pub color: Color, pub state: str }
```

### Audit

```blood
pub struct Finding { pub rule: str, pub about: str }
pub fn audit(s: Screen) -> Vec<Finding>
pub fn is_title_case(text: str) -> bool
```

The rules are listed in [Guidelines](/guidelines/#checked-in-tests).

### Writing

What the editor does with text. A `Written` is a text and what is selected in it, in bytes.

| Function | Returns |
|---|---|
| `act(typing, act)` | The text after a tool such as `.Bold` or `.Checks` was used |
| `heading_to(typing, level)` | The selected lines as headings of one size |
| `enter(typing)`, `tabbed(typing, back)` | The text after Return, or Tab in a list |
| `acts_on(typing)`, `counts(typing)` | Which tools the cursor is inside of; lines, words, line and column |
| `runs_of(text)` | How each stretch of the text looks |

### Tokens

`Color`, `TextStyle`, `Space` and `Symbol`, with `Space.points()` and `Symbol.name()`. See [Tokens](/tokens/).

## plasma.mac

Needs the `plasma.mac.Kit` service, provided in `main`.

| Function | Does |
|---|---|
| `run<S>(name, move state, draw, on, link = .None, work = .None, news = .None, files = .None)` | Runs the app until its window closes |
| `typed_in(label)` | What the field or editor of that name holds |
| `typed()` | What the screen's one field or editor holds |
| `job_of(job)`, `wanted(job)`, `tell(msg)` | For [slow work](/mac/#slow-work): what to do, whether to go on, and how it goes |
| `wake()` | Has `run` send its `news` message, from [any thread](/mac/#news-from-another-thread). Needs `plasma.mac.Waker` instead |
| `autosaved()` | Says below the editor that its text is kept, with the time |
| `opened_link()` | The link that opened the app, once |
| `choose_files(kinds)`, `given_files()` | [Files people give](/mac/#files-people-give): chosen in the system's panel, or dropped and pasted |
| `browse(page)` | Opens a web page |
| `copy(words)` | Puts words on the clipboard |
| `today() -> plasma.Day` | What day it is where the device is. Also in `plasma.phone` |
| `app_folder()` | The bundle's resources folder |

## plasma.phone

Needs the `plasma.phone.Kit` service, provided in each callback. `this` is the scene object UIKit passes in.

| Function | Does |
|---|---|
| `start(c: Callbacks) -> i32` | Starts UIKit with the app's callbacks. Never returns |
| `open(this, scene, name, screens)` | Shows the first screen of each main view |
| `enter(this, msg, screen, animated)` | Pushes a screen, or opens one of an iPad's sidebar's places beside it |
| `update(this, msg, screen)` | Redraws the screen on top |
| `showing_toast(this) -> Option<plasma.Toast>` | The toast on screen now, for an app that draws its screens again from what it stored |
| `renew(this, i, name, screen)` | Redraws main view `i`'s first screen |
| `turn(this, i)` | Changes main view |
| `layout(this) -> Layout` | How big the window is, and how wide the sidebar beside the page: 0 without one |
| `choose(this, i) -> bool` | For tests: does what tapping row `i` of the sidebar would |
| `home(this)` | Goes back to the first screen |
| `open_in(this, i) -> Option<plasma.Msg>` | What the page on top of main view `i` was opened with, also while another tab shows |
| `renew_page(this, i, screen)` | Redraws that page, or with `.None` goes back from it |
| `is_deep(this)` | Whether a screen is pushed, or shows beside a sidebar |
| `here(this)` | The message the top screen was opened with |
| `message_of(this, control)` | The message a pressed control carries |
| `chosen_row(table, path)`, `row_message(screen, i)` | Which row of the first list was chosen, and its message |
| `list_view(table)` | The message of the main view whose list it is, in an app where several have places |
| `typed_in(this, label)`, `typed(this)` | What the field of that name holds, or the screen's one field |
| `typing(this)` | The `name` of the editor that shows, or nothing |
| `given(this) -> str` | What the app gave the editor when its screen was drawn last |
| `autosaved(this)` | Says below the editor that its text is kept, with the time |
| `soon(this, msg)`, `later(this, msg, seconds)` | Sends a message on the next round, or after a while |
| `job_of(job)`, `wanted(this, job)`, `tell(this, msg)` | For [slow work](/iphone/#slow-work) |
| `keep_fresh(this, msg)` | Sends a message when the app returns to the foreground |
| `link_of(contexts)`, `first_link(options)` | A link that opened the app |
| `choose_files(this, msg, from_photos, kinds)`, `words_with(control)` | [Files people give](/iphone/#files-people-give), from Photos or Files, and their paths |
| `ask_which(this, question, ways)`, `say(this, title, words)` | Asks which way to go, and says what has to be read |
| `browse(page)`, `app_folder()` | As on a Mac |
| `asked_for()`, `auditing()`, `audit(this)`, `act_as_asked(this)` | For tests: see [iPhone and iPad](/iphone/#launch-options-for-tests) |

## plasma.window

A program, not a library: `plasma-window NAME COMMAND...`. See [Measuring apps](/measuring/#launch-time).
