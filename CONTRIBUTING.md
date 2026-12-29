# Contributing to Plasma

Thanks for helping. Plasma is small on purpose, and every part of it is checked, so a change usually comes with a test, a refused program, or a use case.

## Setting up

1. Install [Blood 0.0.23](https://github.com/anomalyco/blood/releases/tag/v0.0.23). On a Mac: `sh .garden/blood.sh` installs it in `~/.garden/tools/blood-0.0.23`, to add to your `PATH`, or follow Blood's instructions.
2. For anything that opens a window: a Mac with Apple silicon and macOS 26. For the iPhone renderer, bundles and signing: Xcode 26.
3. For the use cases: `python3 -m pip install robotframework`.

```sh
git clone https://github.com/joe307bad/plasma && cd plasma
blood test core && blood test examples/tour/core
sh refusals/check.sh
blood build tour.mac.main -o target/tour-mac && target/tour-mac
```

## Before you open a pull request

CI runs the first three of these, on Linux. The rest need a Mac; on one, `sh tools/release.sh --check` runs them all at once on what you have committed:

```sh
blood test core
blood test examples/tour/core
sh refusals/check.sh
blood build tour.mac.main -o target/tour-mac
blood check plasma.phone
git commit ... && sh tools/fetched.sh          # builds an app that fetches this commit
robot --outputdir target/robot .garden/tests   # on a Mac
```

A change to how something looks needs a screenshot of the tour, on a Mac and, for `phone/`, from `phone/photograph.sh`. Take it of the window only (`screencapture -l WINDOW_ID`), not the whole screen.

## Where things go

- **`core/`** is the description of a screen. It has no capabilities and no FFI, and must stay that way: everything in it runs on Linux.
- **`mac/` and `phone/`** draw that description. They may only use Apple's own controls. A new Objective-C selector must be added to the package's `ffi.symbols` list, which is reviewed. Other projects fetch them as dependencies, and Blood forbids a fetched package's callbacks from setting up a service with `provide`. So a function AppKit or UIKit calls (`@c_fn`) says `needs { Calls }` and uses only the small `Calls` service beside `Kit`; work it can't do with that is done beforehand and attached to the object it is called on. `tools/fetched.sh` proves it. A new callback must also be added to the `allow_callbacks` lists in `tools/fetched.sh`, `site/content/install.md` and the README.
- **`examples/tour/`** should use every view Plasma has. A new view gets a place in the tour and a test there.
- **`refusals/`** holds one program per compile-time rule.
- **`site/`** is the documentation at [plasma.joebad.com](https://plasma.joebad.com).

## Adding a view

1. Add the variant to `View` in [`core/view.blood`](core/view.blood), with a doc comment saying what it is for.
2. Add the rules that keep it within Apple's guidelines to [`core/audit.blood`](core/audit.blood): names that must not be empty, colours that must not carry meaning alone.
3. Draw it in [`mac/draw.blood`](mac/draw.blood) and [`phone/draw.blood`](phone/draw.blood), with the system's own control. If one platform can't show it yet, say so in its doc comment and draw the closest thing.
4. Use it in the tour, with a test.
5. Document it in [`site/content/views.md`](site/content/views.md) and [`reference.md`](site/content/reference.md).

## Adding a guideline rule

If the rule can be in the types, make it so, and add a program to [`refusals/`](refusals) that breaks it. Its first line says why, as `//! refused: ...`. `refusals/check.sh` requires it to be refused, and `control.blood` must still compile. If the rule depends on real text or layout, add it to the audit, with a test that a screen breaking it is found.

## Documentation

The site is Markdown in [`site/content/`](site/content), one file per page, made into static HTML by [`site/main.blood`](site/main.blood) with [blood-web](https://github.com/anomalyco/blood-web). Its only script is [`site/theme.js`](site/theme.js), for the light and dark button; CI fails if a page gains any other. A new page also needs a line in `entries()` in `main.blood`, which sets its address and its place in the sidebar. Build it and look at it:

```sh
blood build site.main -o target/site-build && target/site-build
python3 -m http.server -d target/site-dist 4173
```

### Pictures

Every picture in [`docs/shots/`](docs/shots) has a Dark Mode twin, `NAME-dark.png`, which the site shows when the page is dark and the README when GitHub is. Take both whenever a screen changes. On a Mac in Dark Mode, with Xcode 26 or later:

```sh
# The Mac tour, light and dark
APPEARANCE=light sh mac/photograph.sh "target/Plasma Tour.app" com.joebad.plasmatour target/shots tour-table=table tour-controls=controls
APPEARANCE=dark sh mac/photograph.sh "target/Plasma Tour.app" com.joebad.plasmatour target/shots tour-table-dark=table tour-controls-dark=controls
# The iPhone tour in the simulator, then in an iPhone's frame
APPEARANCE=dark sh phone/photograph.sh "target/phone/Plasma Tour.app" com.joebad.plasmatour target/shots tour-iphone-table-dark=table
sh site/frame.sh target/shots docs/shots tour-iphone-table-dark
```

A Mac picture is sharpest when the Mac's main screen is a Retina one.

A change to the API changes the pages that describe it, in the same pull request. A merge to `main` that changes `site/` deploys it to Fly.io.

## Releases

A release is made on a Mac, from a clean `main`: `sh tools/release.sh`. It runs every check, pushes `main`, and publishes the next `v0.0.N` with the Mac tour to download. The notes list each commit since the release before, so write commit subjects that read well in that list. Nothing is pushed or released if a check fails.

## Use cases and Garden

Everything Garden reads is in [`.garden/`](.garden). What Plasma must do is in [`.garden/garden.toml`](.garden/garden.toml), as scenarios and use cases. Change it in the same pull request as the code it is about. A Robot test in [`.garden/tests/`](.garden/tests) proves a use case when it is tagged `case:plasma/SCENARIO/CASE`. Garden reads the file at a commit and keeps each result against the commit it tested.

An agent working in this checkout reaches Garden through [`.mcp.json`](.mcp.json), which runs `garden mcp`. Build `garden` from [Blood](https://github.com/joe307bad/blood) with `blood build garden.cli.main -o ~/.local/bin/garden`, and install Robot Framework. Then:

1. `sync_app` with `joe307bad/plasma`, after `.garden/garden.toml` changes on `main`.
2. `tickets` and `show_ticket` for what to work on next.
3. `start_run` with `plasma` for a turn on this machine. It prints the `robot` command that records each test's screenshots and video.
4. `add_evidence` with the run's `output.xml`, then `end_run`.

## Style

- Doc comments say what something is for, in plain words; names are words, not abbreviations.
- Text people see is short and follows Apple's capitalisation: title case for buttons, sentence case for notes.
- Keep commits focused, and say in the message what changed and why.

## Reporting a problem

Open an issue with what you did, what you expected, what happened, and your macOS or iOS version and Blood version. A crash report or a screenshot of the window helps.

## License

By contributing, you agree that your contribution is licensed under the [MIT License](LICENSE).
