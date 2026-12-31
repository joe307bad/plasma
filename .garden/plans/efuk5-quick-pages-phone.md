# Pages of an iPhone app open quicker

- A page is laid out again only once it was scrolled a quarter of a screen, not at every step of a scroll.
- A page that is pushed is laid out once, in the window behind the page that shows. Its screen gets it only after that:
  UIKit takes a screen whose view comes into the window to appear, and said that each page appeared twice.
- A page follows the keyboard only if something on it is typed in.

Proved with two long pages in `bench/long`, which are also built with Plasma 0.0.16 to compare: `.garden/tests/long.robot`.
The tour's own checks on an iPhone and an iPad run again, as every page goes through this.
