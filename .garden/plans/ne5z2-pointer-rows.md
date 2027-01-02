# The row under the pointer, and the line that turns around a dot

Plasma's part of Garden's b9eg7, so every app gets it.

## The row under the pointer, on a Mac

- **One background for the whole app.** It moves into whichever row is under the pointer, behind what is in it. So two rows are never lit, and nothing in a row can move.
- **Looked at anew before each wait for an event.** Scrolling, a list that changes and a page that is drawn again need nothing of their own.
- **Which rows:** lines of tables, long lists, the sidebar, lists of sections, links that fill a line, and headings that fold. What can't be pressed isn't lit, nor is what is chosen already.
- **How faint:** 6 % of the text's colour, and 10 % when more contrast is asked for. A chosen row stands out more in each look.
- **Lists of sections:** all of a line can be pressed now, not only its word, so what is lit is what can be pressed.

## The line around a dot

2.5 points wide instead of 1.5, and in its dot's colour, on a Mac and an iPhone. The gap to the dot stays 2 points.

## How it is tested

`rows.robot` gives the app the event it would get, as nobody's pointer may be taken, and measures pictures of it. `PLASMA_DO="point X,Y"` is new for that, and `say` tells which part is lit.

What isn't tested: that macOS sends these events for a real pointer. It does so for a tracking area, which is AppKit's own.

## What a review found

- Lists, the sidebar and sheets wake the loop when they scroll, as the page did.
- A pointer that leaves the main window while a sheet is up is noticed.
- A sheet that is drawn again is laid out before its row is looked for.
- After the system's file panel, no row is lit until the pointer moves.
- The line around a dot gets its colour anew when the Mac or the iPhone turns dark or light.

The first and the last have tests. The others need a real pointer, a sheet with rows, or the system's panel, which would take the screen.
