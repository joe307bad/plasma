"""Long pages of an iPhone app, in bench/long, for long.robot. The same app is built with Plasma 0.0.16 too, to compare."""
import os, re, shutil, statistics, struct, time

from robot.api.deco import keyword, library

from device import ROOT, SHOTS, TARGET, Phone, helper, run, until

BEFORE = 'v0.0.16'
READ, TYPE, TEXT, LIST, ASK, AGAIN = 1, 2, 3, 4, 5, 6  # bench/long/main.blood
TURNS, OPENINGS = 4, 16
NOW, THEN = 'com.joebad.long', 'com.joebad.longbefore'

GREY = 50  # of 255
CLOCK = 170  # as many lines of points at the top of a picture have the time in them


def points(picture):
    """How wide and high a picture is, and each of its lines of points from the top."""
    flat = picture[:-3] + 'bmp'
    run('sips', '-s', 'format', 'bmp', picture, '--out', flat)
    with open(flat, 'rb') as f:
        b = f.read()
    os.remove(flat)
    start, (wide, high), deep = struct.unpack_from('<I', b, 10)[0], struct.unpack_from('<ii', b, 18), struct.unpack_from('<H', b, 28)[0]
    line = (wide * deep + 31) // 32 * 4
    rows = [b[start + y * line:start + (y + 1) * line] for y in range(abs(high))]
    return wide, abs(high), rows if high < 0 else rows[::-1]


@library(scope='SUITE')
class long:
    def __init__(self):
        self.phone = None
        self.before = False  # whether the app with the older Plasma is there

    @keyword
    def long_pages_are_on_an_iphone(self):
        self._build(ROOT, NOW)
        self.phone = Phone()
        self.phone.install(os.path.join(TARGET, 'long', 'Long.app'), NOW)

    @keyword
    def the_iphone_goes(self):
        if self.phone:
            self.phone.close()

    def _build(self, root, bundle):
        run('sh', 'phone/bundle.sh', 'long.phone', 'long_main', 'Long', bundle, '1.0', '1', 'sim', 'target/long', 'examples/tour/icon.png', cwd=root)

    def _needs_before(self):
        if not self.before:
            self._build_before()
            self.before = True

    def _build_before(self):
        old = os.path.join(TARGET, 'before')
        shutil.rmtree(old, ignore_errors=True)
        os.makedirs(old)
        run('sh', '-c', 'git archive %s | tar -x -C "$0"' % BEFORE, old)
        shutil.copytree(os.path.join(ROOT, 'bench', 'long'), os.path.join(old, 'bench', 'long'))
        with open(os.path.join(old, 'workspace.blood')) as f:
            members = f.read()
        with open(os.path.join(old, 'workspace.blood'), 'w') as f:
            f.write(members.replace('"core",', '"core", "bench/long",', 1))
        self._build(old, THEN)
        self.phone.install(os.path.join(old, 'target', 'long', 'Long.app'), THEN)

    def _clicks(self, bundle, clicks, **more):
        """Presses, and for each: its kind, how long it took and how much of that was the app's own work, in ms, then how far
        the page is scrolled and how many points of it are empty."""
        self.phone.start(bundle, '-PlasmaClicks', clicks, **more)
        n = len(clicks.split(','))
        until('%d presses' % n, lambda: self.phone.said().count('scrolled ') >= n, 120)
        said = self.phone.said()
        return [(int(k), int(t) / 1000, int(w) / 1000, int(y), int(e)) for k, t, w, y, e in re.findall(r'click (\d+) \d+ (\d+) \w+ (\d+)\nscrolled (\d+) empty (-?\d+)', re.sub(r'(?m)^\d{4}-.*\n', '', said))]

    @keyword
    def pages_open_sooner_than_before(self, kind='read'):
        self._needs_before()
        # The first page after a start is slower in both, as UIKit makes what it keeps; it is one of the presses but isn't counted.
        clicks = ', '.join('600 %d %d, 600 0 0' % (TEXT if kind == 'text' else READ, i) for i in range(OPENINGS + 1))
        took = {(b, what): [] for b in (THEN, NOW) for what in ('opens', 'Back')}
        for turn in range(TURNS):
            for b in (THEN, NOW) if turn % 2 == 0 else (NOW, THEN):
                for kind, ms, *_ in self._clicks(b, clicks)[2:]:
                    took[b, 'Back' if kind == 0 else 'opens'].append(ms)
        wrong = []
        for what in ('opens', 'Back'):
            half, most = ([statistics.quantiles(took[b, what], n=100)[at] for b in (THEN, NOW)] for at in (49, 94))
            print('%s, %d times each: half within %.0f ms, before %.0f; 95 of 100 within %.0f ms, before %.0f' % (what, len(took[NOW, what]), half[1], half[0], most[1], most[0]))
            if half[1] >= half[0] or most[1] >= most[0]:
                wrong.append(what)
        assert not wrong, 'no quicker than with %s: %s' % (BEFORE, wrong)

    @keyword
    def a_page_that_is_scrolled_at_once_is_whole(self):
        got = self._clicks(NOW, '1500 drag 900, 800 %d 1, 1 drag 400, 1 drag 900, 300 drag 6000, 500 scroll 3000, 500 0 0' % READ)
        print(got)
        assert [g[4] for g in got] == [0] * len(got), 'empty points in sight: %s' % got
        assert got[0][3] == 900 and got[-1][3] == 900, 'left at %d, back at %d' % (got[0][3], got[-1][3])
        assert got[-2][3] == 3000, got
        self.phone.shows('iphone-long-back', 'First', 'Page 1')

    @keyword
    def a_long_text_is_whole_wherever_it_is_scrolled(self):
        """At once after it opened, a little at a time, and to its end, where the last words have to be."""
        got = self._clicks(NOW, '1500 %d 1, 1 drag 500, 300 drag 1000, 16 drag 1500, 16 drag 2000, 500 scroll 99999' % TEXT)
        print(got)
        assert [g[4] for g in got] == [0] * len(got), 'empty points in sight: %s' % got
        # Every line of it is seen somewhere on the way: a screen shows more than the 500 points between two places.
        seen = ''
        for at in (0, 500, 1000, 1500, 99999):
            self._clicks(NOW, '1500 %d 1, 500 scroll %d' % (TEXT, at))
            seen += ' ' + self.phone.shows('iphone-long-text-%s' % ('end' if at == 99999 else at), 'Criterion 8' if at == 99999 else 'Step')
        lines = ['Step %d' % i for i in range(1, 25)] + ['Criterion %d' % i for i in range(1, 9)]
        lost = [x for x in lines if not re.search(x + r'\b', seen)]
        assert not lost, 'never seen: %s' % lost

    @keyword
    def a_card_above_a_list_is_whole(self):
        self.phone.start(NOW, '-PlasmaClicks', '1000 %d 1' % LIST)
        self.phone.shows('iphone-long-list', 'Details', 'Detail 1', 'Detail 8', 'Plant 1')

    @keyword
    def its_title_is_whole_at_every_size_and_from_the_right(self):
        """The table's corners once cut off its first letter, and from the right they would cut the last."""
        try:
            for size in ('extra-small', 'large', 'accessibility-extra-extra-extra-large'):
                run('xcrun', 'simctl', 'ui', self.phone.id, 'content_size', size)
                for way, more in (('left', []), ('right', ['-AppleTextDirection', 'YES', '-NSForceRightToLeftWritingDirection', 'YES'])):
                    self.phone.start(NOW, '-PlasmaClicks', '1000 %d 1' % LIST, *more)
                    name = 'iphone-long-list-%s-%s' % (way, 'largest' if 'accessibility' in size else size)
                    self.phone.shows(name, 'Details', 'Detail 1')
                    time.sleep(1)  # the page has slid in by then
                    self.phone.shows(name, 'Details', 'Detail 1')
        finally:
            run('xcrun', 'simctl', 'ui', self.phone.id, 'content_size', 'large')

    @keyword
    def a_page_without_a_list_is_drawn_as_before(self):
        """Everything under the clock stands where it stood with the older Plasma. Notes are a darker grey since then, which is less
        than GREY (and the hint in a field is darker still, so that page isn't here); whatever moved by a point, or is cut off, differs by more."""
        self._needs_before()
        for kind, name, sees in ((READ, 'read', 'To Read'), (TEXT, 'text', 'Step 1')):
            drawn = []
            for bundle, when in ((THEN, 'before'), (NOW, 'now')):
                picture = 'iphone-long-same-%s-%s' % (name, when)
                self.phone.start(bundle, '-PlasmaClicks', '1000 %d 1' % kind)
                self.phone.shows(picture, sees)
                time.sleep(1)  # the page has slid in by then
                self.phone.shows(picture, sees)
                drawn.append(points(os.path.join(SHOTS, picture + '.png')))
            (wide, high, then), (w, h, now) = drawn
            assert (wide, high) == (w, h)
            other = [y for y in range(CLOCK, high) if then[y] != now[y] and max(abs(a - b) for a, b in zip(then[y], now[y])) > GREY]
            assert not other, '%s: %d of %d lines of points differ, from %d to %d' % (name, len(other), high, other[0], other[-1])

    @keyword
    def what_is_typed_stays_above_the_keyboard(self):
        lib = helper('typing.m', True)
        for kind, name in ((TYPE, 'To Type In'), (READ, 'To Read')):
            self.phone.start(NOW, '-PlasmaClicks', '1000 %d 1' % kind, helper=lib, TYPE_AFTER='4')
            self.phone.says('with the keyboard' if kind == TYPE else 'no field')
            ends = [tuple(map(int, x)) for x in re.findall(r'page ends at (\d+), keyboard begins at (\d+), screen is (\d+)', self.phone.said())]
            print(name, ends)
            assert ends[0][0] == ends[0][2], 'without the keyboard the page doesn\'t fill the screen: %s' % (ends,)
            if kind == TYPE:
                assert ends[1][0] == ends[1][1] < ends[1][2], 'the page goes on under the keyboard: %s' % (ends,)
            self.phone.shows('iphone-long-%s' % ('keyboard' if kind == TYPE else 'whole'), name)

    @keyword
    def typing_goes_on_above_a_list(self):
        self.phone.start(NOW, '-PlasmaClicks', '1000 %d 1, 6000 %d 0' % (ASK, AGAIN), helper=helper('typing.m', True), TYPE_AFTER='4', TYPE_WORDS='fern', TYPE_REPORT='20')
        self.phone.says('cursor')
        said = [l for l in self.phone.said().splitlines() if 'cursor' in l][-1]
        print(said)
        assert 'another field, hint Something else' in said, 'the page was not drawn again: ' + self.phone.said()
        assert 'words fern, keyboard yes, cursor 1' in said, 'typing ended when the page was drawn again: ' + said
        self.phone.shows('iphone-long-ask', 'To Ask')

    @keyword
    def each_page_appears_once_to_uikit(self):
        self._clicks(NOW, '1500 %d 1, 1500 0 0, 1500 %d 2, 1500 0 0' % (READ, TYPE))
        said = self.phone.said()
        print(said)
        assert 'nbalanced' not in said, said
        self.phone.shows('iphone-long-once', 'First')
