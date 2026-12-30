---
title: Guidelines
description: Which of Apple's Human Interface Guidelines Plasma enforces, and whether the compiler, a test or a real screen catches each one.
---

Each rule is checked as early as it can be. What a type can express is refused by the compiler. What depends on the words is checked by `plasma.audit` in your tests. What depends on layout is checked on a real screen.

## Refused by the compiler

`refusals/` holds one small program for each rule. Every one must fail to compile, and `control.blood`, which keeps every rule, must compile, so each is known to fail for its own reason:

```sh
sh refusals/check.sh
```

| You can't | Refused program | Because |
|---|---|---|
| give a colour as a number | `color` | Dark Mode and contrast settings would be ignored |
| give a font size | `size` | text must follow the reader's chosen size |
| space things in points | `spacing` | screens would drift apart |
| name a symbol that doesn't exist | `symbol` | it would show nothing |
| show a picture without saying what it means | `unlabelled` | VoiceOver would skip or misread it |
| make an icon button without a title | `icon` | VoiceOver would have nothing to say |
| make a destructive button without a confirmation | `destructive` | one slip would lose data |
| give a screen two main actions | `two_primaries` | neither would stand out |
| leave open whether a screen has a main action | `no_primary` | it has to be a decision |
| put Liquid Glass in the content | `glass` | it belongs to controls and navigation |
| make a sheet without a way out | `sheet` | people would be stuck in it |
| ask a question without a Cancel | `alert` | it wouldn't be a question |
| build a button around its constructors | `forged` | every rule above could be avoided |

This is the whole program for the confirmation rule:

```blood
fn bad() -> plasma.Button { plasma.Button.destructive("Delete", plasma.Msg { kind: 1 }) }
```

## Checked in tests

`plasma.audit(screen)` returns a list of `Finding`s, each with the rule it breaks and what breaks it. An empty list means nothing does.

| Rule | Applies to |
|---|---|
| Button titles are short, at most 24 characters | buttons |
| Button titles use title case | buttons |
| Button titles have no full stop | buttons |
| At most 5 toolbar buttons | `tools` |
| Two to five main views, or none | `tabs` |
| A tab's name is one word | `tabs` |
| The tabs and the sidebar show where you are | `tab`, `selected` |
| Every place has a name | places |
| Places nest one level at a time, three at most | places |
| A choice has a name, options, and one of them chosen | choices and the sort order |
| No empty text and no empty groups | text, groups |
| Pictures and videos say what they show | images, pictures, video, links |
| Bars are never colour and length alone, and stay inside their scale | meters |
| Every field and control has a name | fields, editors, switches, menus, dates, segments, sliders, steppers |
| Fields on one screen or sheet have different names | fields, editors, dates |
| A menu has two options or more, with names, one of them chosen | menus |
| A sheet asks for something | `sheet` |
| An alert asks one short question | `alert` |
| Two to five segments, with short names, one of them chosen | segments |
| A value is said in words, and stays inside its scale | sliders, steppers, dates |
| One to eight steps, each with a name and state | steps |
| A table names its columns, and its lines have a name and a cell for each | tables |
| Dots are never colour alone | table cells |
| Sections show which one is open | sections |
| A list has a name, comes last on its screen, and every line of it has a name | lists |
| A list's chosen line is one of its lines | lists |
| A drawing says what it shows, isn't empty, and keeps its shapes inside its frame | drawings |
| Progress says what is going on and how far it is, from nothing to all of it | progress |
| Slow work shows that it goes on: progress, a live dot or a toast | `work` |
| Screens stay shallow: at most 6 levels | the body |
| A toast says what is happening, in one short sentence | `toast` |

Audit every screen your app can show, not only the first. [Testing](/testing/) shows how.

## Checked on a real screen

`phone/photograph.sh` opens every screen of an app in a simulated iPhone, or with `DEVICE=ipad` an iPad, at the smallest, usual and largest text sizes, and checks that:

- no text is cut off or outside the screen
- every control is at least 44 by 44 points. UIKit fixes the size of a switch, a stepper and a date below that, so for those the line they sit on must be 44 points high, as in Settings
- every control has a name for VoiceOver
- an iPad's sidebar shows which place is open

A toast can't break the rest of its rules, because they are types: a failed one always has a Dismiss button, and a done one always goes away.

## Not checked

Contrast ratios, whether the words make sense, whether an app asks before collecting data, and how an app looks in an iPad's smaller windows. Passing every check isn't the same as passing App Store review.
