# On a Mac, a table's columns are as wide as their words

Each column after the first was 72 points wide, whatever was in it. Now it takes what its longest words and its name need, and
never less than before. All columns together take at most 240 points more than they did, so the first keeps its room. Words that
need more than that end in dots, and a tip says them whole.

Words far shorter than the longest of their column aren't measured, and the same words only once: a table may have hundreds
of lines.

Proved in `.garden/tests/pages.robot`, which measures every word of a table against the room it has.
