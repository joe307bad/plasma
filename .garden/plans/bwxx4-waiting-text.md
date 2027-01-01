# A page with a long text opens quicker on an iPhone

- A card or a column with more than five items shows with the first three. The others are made at once, as making them is quick, but they are laid out only when they are nearly in sight, a few at a time. That is how the lines of a table came already.
- What waits is in one queue, in the order of the page. An item that has waiting items itself comes before them.
- A page with something to type in lays out everything, as before: its fields are kept from one drawing to the next.
- What stands above a native list is laid out at once too: it is a cell of the list.
- A page that nobody scrolls keeps only the lines that show and a quarter of a screen more. The others are made and measured, then taken off the page, and their height stays. UIKit goes through every view of both pages when one opens or goes back, so this makes both quicker. Once the page is scrolled they are put back before the next picture is drawn.

`bench/long` has a page with such a text. `.garden/tests/long.robot` compares it with Plasma 0.0.16 and scrolls it at once after it opened.
