# A small field in a line of links that narrows what is below it

Garden's Track needs a box beside its sorts and filters (ticket bjwc4). Plasma has no field that answers while somebody types, other than an editor.

- `Links` takes a `find: Option<Find>`: a label, what is in it, a message that is sent with every change, and what VoiceOver reads once the page changed.
- On a Mac it is a search field at the right end of the line. Command-F puts the cursor in it and Escape empties it. On an iPhone it is a search field that comes first in the line.
- The page is drawn again with each letter. The field stays the same one, so the cursor, a selection and a letter that is still being composed stay.
- VoiceOver is told how much was found, without the cursor moving.

Not part of it: a field that keeps what was looked for when the app is opened again. That is for the app to decide.
