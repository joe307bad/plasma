# A title above a list on an iPhone is shown whole

On an iPhone, the first letter of a card's title was cut off when the card stood above a native list: "Details" read "etails".

What is above the list was a cell of an inset grouped table. Such a table masks its cells with a card's round corners, also a cell without a background, and a title stands right in that corner. Clearing the cell's background configuration doesn't change that (tried).

So what is above the list is the header of a part without rows now. UIKit doesn't mask headers. It begins 16 points under the bar, as a page without a list does.

The test reads the title at the smallest, the usual and the largest text size, from the left and from the right. It failed before.
