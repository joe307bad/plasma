# An editor that fills its page

Plasma's part of Garden's b9eg7, so every app gets it.

## What is new

- **`Editor { fills: true }`** takes the room that the rest of the page leaves. What comes after it, such as a line of buttons, stays in sight at the bottom.
  - On a Mac the page is as high as the window, and the editor gets what is left, 200 points at least. In a lower window the page scrolls.
  - On an iPhone the page ends above the keyboard, or else above the tab bar. The editor gets 160 points at least.
  - One thing at most fills a page: the audit says so if an editor and a list both would, or two editors.
- **`Button.once_typed(editor, was)`** can be pressed only while that editor holds something else than `was`. It follows every key, and the page isn't drawn again for it, so the cursor and the keyboard stay. The audit names a button that waits for an editor that isn't there.
- **An editor nobody has typed in follows the app.** When its `value` changes, it shows that. Once something was typed, drawing again keeps it, as before.
- **Tabs in one line** need nothing new: `Segments` is that.

## Choices

- An ordinary editor stays as high as it was, 400 points on a Mac. Only `fills` changes that.
- The tour has a new place, Tabs, which shows all of it.

## How it is tested

`filled.robot` and `filled-iphone.robot` read where everything is from the system's own tree of elements, change the window's size, type, and turn the iPhone. Nobody's screen, pointer or keyboard is taken.

## What a review found

- The same editor on two pages took the height of the first one along.
- A button in the toolbar, in the menu bar or of a sheet on an iPhone waits as well now.
- What was typed and taken back counts as typed, so a late answer of a server can't bring it back.
- A waiting button keeps the keyboard when its page is drawn again.
- A toast no longer lies over the buttons: it floats over the end of the text, which scrolls.
- The audit names an editor that would fill a group, a fold or a column, and a button that waits for an editor that is folded away. In a sheet on a Mac an editor has its ordinary height.

## At the largest text

- The tour's Tabs page never came to rest on an iPhone at the largest text: its layout went on without end and took 70 MB more each second. It was the line of two buttons, also with an ordinary editor. Four such lines on pages without an editor do come to rest, but their words break in the middle.
- So at the accessibility sizes a line with two buttons or more puts them below each other.
- `phone/photograph.sh` ends an app that is stuck or has 2 GB, and its log names the screen.
