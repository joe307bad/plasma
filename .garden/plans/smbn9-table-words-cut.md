# On a Mac, a table's columns are as wide as their words

Each column after the first was 72 points wide, whatever was in it. Now it takes what its longest words and its name need, and
never less than before. All columns together take at most 240 points if that is more than they had, so that the first keeps
almost half in the smallest window and in a sheet. Beside a list of sections they get nothing more, as there is no room. Columns that need little leave the rest to the others. Words that still don't fit end
in dots, and a tip says them whole. A table with four columns or more, or beside sections, stays as it was, except for the dots and the tip.

The widths don't follow the window: a page is drawn once, and its lines grow with the window without being drawn again.

A page with 500 lines takes as long as before: only the 20 texts of a column that are likeliest to be its widest are measured.

Proved in `.garden/tests/pages.robot`, which measures every word of a table against the room it has.
