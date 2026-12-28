---
title: Measuring apps
description: How launch time and memory are measured, and how a Plasma app compares with the apps Apple ships.
---

## Results

Medians on GitHub's macOS 26 runner, for an app built with Plasma against apps Apple ships:

| | Plasma app | TextEdit | Calculator | Activity Monitor |
|---|---|---|---|---|
| Launch to window | 590 ms | 724 ms | 1012 ms | 888 ms |
| Memory | 24.8 MB | 33.8 MB | 39.6 MB | 37.3 MB |

Apple's apps do more than a small Plasma app does, so this shows that Plasma adds little, not that it makes a better editor. These figures were measured with Garden for Mac; `.garden/garden.toml` now measures the tour the same way.

## Launch time

`plasma-window NAME COMMAND...` starts a command and waits until an app called `NAME` has an ordinary window on screen, then prints how long that took. It works with any Mac app, not only Plasma's:

```sh
blood build plasma.window.main -o target/bin/plasma-window
target/bin/plasma-window TextEdit open -n -a TextEdit
```

## Memory

`bench/memory.sh OWNER APP` opens an app, waits three seconds after its window shows, and prints its memory footprint in MB as Activity Monitor counts it.

## Benchmarks in .garden/garden.toml

`[[benchmark]]` entries name a command to time, the apps to compare it with, and how many samples to take:

```toml
[[benchmark]]
name = "launch to window"
metric = "printed"
before = "pkill -9 -x 'Plasma Tour'; sleep 0.5"
run = "plasma-window 'Plasma Tour' open -n 'target/Plasma Tour.app'"
samples = 30
warmup = 2

[[benchmark.baseline]]
name = "TextEdit"
before = "pkill -9 -x TextEdit; sleep 0.5"
run = "plasma-window TextEdit open -n -a TextEdit"
```

A `[[guardrail]]` names a benchmark, and in `of` the baseline it must not be slower than. The check fails only when Garden is sure it is slower.

## Noisy machines

Shared runners are noisy. When the samples of two apps overlap too much to tell them apart, the answer is "unsure" rather than a guess: run it again, or on a quieter machine.
