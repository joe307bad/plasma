---
title: Buttons
description: Ordinary, icon and destructive buttons, confirmations, turning a button off, and the rules for their titles.
---

A `plasma.Button` can only be made by its constructors. Its fields are private, so every rule the constructors keep always holds.

## The three kinds

| Constructor | For |
|---|---|
| `Button.new(title, message)` | An ordinary button |
| `Button.icon(symbol, title, message)` | A button that shows a symbol. The title is the tooltip on a Mac and what VoiceOver reads |
| `Button.destructive(title, message, confirmation)` | Something that can't be undone |

```blood
plasma.Button.new("Run Again", plasma.Msg { kind: RUN })
plasma.Button.icon(.Refresh, "Refresh", plasma.Msg { kind: REFRESH })
```

A title can't be empty. That is a precondition of each constructor, checked when it is called.

## Destructive buttons

A destructive button can't be made without the question asked before it acts:

```blood
let ask = plasma.Confirmation.new("Delete this ticket?", "Its results stay in the history.", "Delete")
plasma.Button.destructive("Delete", plasma.Msg { kind: DELETE }, ask)
```

`Confirmation.new` takes the question, a detail under it, and the words on the confirming button. On a Mac, pressing the button shows a system alert with that button marked destructive and Cancel beside it; the message is sent only if the person confirms.

An iPhone asks in the same way. The menu item that a Mac has for the button asks too.

## Turning a button off

```blood
plasma.Button.new("Reset", plasma.Msg { kind: RESET }).enabled_if(m.count > 0)
```

A disabled button stays where it is, dimmed, so the screen doesn't move under the pointer.

## Where buttons go

| Where | How | For |
|---|---|---|
| The main action | `Primary.action(button)` | The one thing this screen is for |
| The toolbar | `s.tools` | Actions on the whole screen, five at most |
| The content | `.Press { button }` | Actions on one part of the screen |

## Titles

The audit checks every button's title:

- at most 24 characters
- title case, such as "Save as Draft": small words like "as", "of" and "the" stay lower case inside a title
- no full stop at the end

## Reading them in tests

`title()`, `symbol()`, `message()`, `confirmation()` and `is_enabled()` read a button back, so a test can press one by sending its message:

```blood
let b = draw(m).primary()[0].clone()
on(mut m, b.message())
```
