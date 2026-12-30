---
title: Testing
description: Unit tests and audits of every screen, the refusal checks, use-case tests with Robot Framework, and checks on a simulated iPhone.
---

## Four levels

| Check | Command | Runs on |
|---|---|---|
| Unit tests, and the audit of every screen | `blood test app` | anywhere |
| Every guideline refuses a program that breaks it | `sh refusals/check.sh` | anywhere |
| Use cases, on a real window | `robot .garden/tests` | a Mac |
| Layout at every text size | `sh phone/photograph.sh APP ID OUT` | a Mac with Xcode 26 |

Plasma's CI runs the first two on every pull request, on Linux. `sh tools/release.sh --check` runs all four on a Mac, and a release needs it to pass.

## Unit tests

Screens are data, so `draw` and `on` are ordinary functions:

```blood
test "the counter, the greeting and the table change what is shown" {
    let m = Model {}
    m.go("controls")
    on(mut m, plasma.Msg { kind: ADD })
    assert "${draw(m).body}".contains("1 of 10")
    m.go("table")
    assert draw(m).subtitle == "2 of 3 left" && draw(m).primary().is_empty()
}
```

`"${draw(m).body}"` prints the whole body, which is the quickest way to ask whether something is shown.

## Audit every screen

Give the app a function that lists every message that leads somewhere, and audit what each one shows:

```blood
pub fn everywhere() -> Vec<plasma.Msg> {
    let out: Vec<plasma.Msg> = []
    for i in 0..PLACES.len() { out.push(plasma.Msg { kind: GO, arg: i }) }
    out
}

test "every screen keeps Plasma's rules" {
    let m = Model {}
    for msg in everywhere() {
        on(mut m, msg)
        assert plasma.audit(draw(m)) == []
    }
}
```

When a screen breaks a rule, the failing assertion prints the findings.

## Use cases with Robot Framework

`.garden/tests/tour.robot` proves Plasma's use cases on a real Mac window: the refusals, the audit, and the tour opening at each place. Each test carries a tag naming the use case it proves, such as `case:plasma/production/mac`:

```sh
python3 -m venv .venv && .venv/bin/pip install robotframework
.venv/bin/robot --outputdir target/robot .garden/tests
```

## Garden

Plasma is the first project driven by [Garden](https://github.com/joe307bad/blood/tree/main/garden), a software factory. Everything Garden reads lives in the repository's `.garden/` folder. `.garden/garden.toml` lists what Plasma must do as scenarios and use cases, with their setup and verification tasks and benchmarks. Garden reads it at an exact commit through GitHub's API, and keeps every Robot result, screenshot and video against the commit and the commit message it tested.

## Without taking over the Mac

Set these in the environment of a Mac app that a test starts, so somebody can go on working meanwhile:

| Variable | Effect |
|---|---|
| `PLASMA_BEHIND=1` | The window opens behind all others, with no icon in the Dock. The app never takes the keyboard, and opens no browser |
| `PLASMA_TYPE=TEXT` | Fills in the screen's field, or searches its list |
| `PLASMA_PRESS=KIND` | Does what a button with that message kind would |
| `PLASMA_PACE=1` | Says on stderr how long the app takes to answer an event, and how much of that is the screen thread's own work |
| `PLASMA_SCROLL=1` | Scrolls the page's list from its first line to its last, ten lines a frame, and says how long the frames took |

`screencapture -l WINDOW` photographs a window that others cover.

## On a simulated iPhone

```sh
sh phone/photograph.sh build/MyApp.app com.example.myapp shots welcome= table=table
```

Each `NAME=PATH` photographs the screen at `PATH`, which the app receives as `-PlasmaOpen`; an empty path is where it opens. `NAME=PATH?TEXT` also searches the list there for `TEXT`. Every screen is also audited on the device at three text sizes. The script needs Xcode 26 and a booted or bootable iPhone simulator.
