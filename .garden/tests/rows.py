"""The row under the pointer, and the line that turns around a dot, in the tour on a Mac, for rows.robot. The pointer stays where it
is, as somebody may be working here: the app is given the event it would get. What shows is measured in pictures of the app."""
import math, os, re, time

import Quartz as Q
from Foundation import NSURL
from robot.api import logger
from robot.api.deco import keyword, library

from device import HERE, SHOTS, TARGET, Mac, Phone, helper, run, until

WIDE, HIGH = 980, 660
TOUR = os.path.join(TARGET, 'tour-mac')
DARK, LIGHT = ('-AppleInterfaceStyle', 'Dark'), ('-NSRequiresAquaSystemAppearance', 'YES')
# A row of each kind: its place in the tour, a point on it, and another point on the same row.
ROWS = {
    'a table': ('table', (600, 375), (300, 400)),
    'a list': ('list', (500, 300), (800, 295)),
    'the sidebar': ('table', (100, 238), (200, 245)),
    'a list of sections': ('sections', (300, 200), (400, 205)),
    'a heading that folds': ('table', (600, 222), (290, 222)),
}


class Picture:
    def __init__(self, path, wide=WIDE):
        i = Q.CGImageSourceCreateImageAtIndex(Q.CGImageSourceCreateWithURL(NSURL.fileURLWithPath_(path), None), 0, None)
        self.w, self.h = Q.CGImageGetWidth(i), Q.CGImageGetHeight(i)
        self.scale = self.w / wide
        self.all = bytearray(self.w * self.h * 4)
        c = Q.CGBitmapContextCreate(self.all, self.w, self.h, 8, self.w * 4, Q.CGColorSpaceCreateWithName(Q.kCGColorSpaceSRGB), Q.kCGImageAlphaPremultipliedLast)
        Q.CGContextDrawImage(c, Q.CGRectMake(0, 0, self.w, self.h), i)

    def part(self, x, y, w, h):
        """Its rows of pixels, for a part in points."""
        s = self.scale
        for row in range(max(0, round(y * s)), min(self.h, round((y + h) * s))):
            at = row * self.w * 4
            yield self.all[at + max(0, round(x * s)) * 4:at + min(self.w, round((x + w) * s)) * 4]

    def at(self, x, y):
        i = (min(self.h - 1, int(y * self.scale)) * self.w + min(self.w - 1, int(x * self.scale))) * 4
        return tuple(self.all[i:i + 3])

    def ground(self, *box):
        seen = {}
        for row in self.part(*box):
            for i in range(0, len(row), 4):
                c = tuple(row[i:i + 3])
                seen[c] = seen.get(c, 0) + 1
        return max(seen, key=seen.get)


def light_of(c):
    part = lambda v: v / 255 / 12.92 if v <= 10 else ((v / 255 + 0.055) / 1.055) ** 2.4
    return 0.2126 * part(c[0]) + 0.7152 * part(c[1]) + 0.0722 * part(c[2])


def contrast(a, b):
    a, b = sorted((light_of(a), light_of(b)))
    return (b + 0.05) / (a + 0.05)


def near(a, b, by=40):
    return all(abs(x - y) <= by for x, y in zip(a, b))


@library(scope='SUITE', auto_keywords=False)
class rows:
    def _tour(self, name, place, steps, *options, says=1, settle=0.6, **env):
        """Opens the tour, has it take steps, and gives its picture and which part it says is lit."""
        path = os.path.join(SHOTS, 'rows-%s' % name)
        for end in ('.txt', '.png'):
            if os.path.exists(path + end): os.remove(path + end)
        m = Mac(TOUR, '--show', place, *options, PLASMA_DO='; '.join([*steps, 'say ' + path + '.txt']), **env)
        try:
            until('what the tour says', lambda: os.path.exists(path + '.txt') and os.path.getsize(path + '.txt') or m.p.poll() is not None, 30)
            if m.p.poll() is not None: raise AssertionError('the tour ended: ' + open(m.log).read()[-300:])
            time.sleep(settle)
            m.picture(path + '.png')
        finally:
            m.close()
        logger.info('<p>%s</p><img src="%s.png" width="700">' % (name, path), html=True)
        said = [l for l in open(path + '.txt').read().splitlines() if l.startswith('lit: ')]
        if len(said) != 1: raise AssertionError('the tour says %s' % said)
        return Picture(path + '.png'), tuple(int(n) for n in said[0][5:].split())

    def _lit(self, name, place, at, *options, **env):
        return self._tour(name, place, ['point %d,%d' % at], *options, **env)

    @keyword
    def the_row_under_the_pointer_is_lit(self, kind):
        """All of the row, and only that: the rest of the window is the same to the last pixel, and so are the words in the row."""
        place, at, other = ROWS[kind]
        name = kind.replace(' ', '-')
        plain, none = self._tour(name + '-plain', place, [])
        if none: raise AssertionError('%s is lit before the pointer is there' % (none,))
        seen, lit = self._lit(name + '-lit', place, at)
        if not lit: raise AssertionError('nothing is lit at %s' % (at,))
        x, y, w, h = lit
        for px, py in (at, other):
            if not (x <= px < x + w and y <= py < y + h): raise AssertionError('%s isn\'t in what is lit, %s' % ((px, py), lit))
        if h > 50: raise AssertionError('more than a row is lit: %s' % (lit,))
        was, now = plain.ground(*lit), seen.ground(*lit)
        logger.info('lit: %s, from %s to %s, %.3f to 1' % (lit, was, now, contrast(was, now)))
        if was == now: raise AssertionError('the row looks the same: %s' % (was,))
        # Around it nothing changed. A dot somebody works on turns, so it is left out.
        for box in ((0, 52, WIDE, y - 54), (0, y + h + 2, WIDE, HIGH - y - h - 14), (0, 52, x - 2, HIGH - 64), (x + w + 2, 52, WIDE - x - w - 2, HIGH - 64)):
            if box[2] <= 0 or box[3] <= 0: continue
            self._same(plain, seen, box, 'table' if place == 'table' else '')
        # The words in it are where they were: what stood out from the ground before still does, and nothing else.
        step = 0
        for a, b in zip(plain.part(x + 8, y + 2, w - 16, h - 4), seen.part(x + 8, y + 2, w - 16, h - 4)):
            for i in range(0, len(a), 4):
                if place == 'table' and 800 * plain.scale < i / 4 + x * plain.scale < 860 * plain.scale: continue
                # What has the same colour in both stayed: an icon's own can be on either side of the limit below, once its ground is lighter.
                if near(a[i:i + 3], b[i:i + 3], 2): continue
                strong = contrast(a[i:i + 3], was) > 3
                if strong != (contrast(b[i:i + 3], now) > 3): step += 1
        if step > w * h * plain.scale ** 2 * 0.01: raise AssertionError('%d pixels of the row\'s words moved' % step)

    def _same(self, a, b, box, turns):
        for n, (p, q) in enumerate(zip(a.part(*box), b.part(*box))):
            if p == q: continue
            for i in range(0, len(p), 4):
                x, y = box[0] + i / 4 / a.scale, box[1] + n / a.scale
                if turns and 805 < x < 850 and 365 < y < 412: continue
                if not near(p[i:i + 3], q[i:i + 3], 6): raise AssertionError('it changed at %d, %d: %s, %s' % (x, y, tuple(p[i:i + 3]), tuple(q[i:i + 3])))

    @keyword
    def nothing_is_lit_at(self, place, x, y, why):
        """Nor is anything else about the page different."""
        name = why.replace(' ', '-').replace("'", '')
        plain, _ = self._tour(name + '-plain', place, [])
        seen, lit = self._lit(name, place, (int(x), int(y)))
        if lit: raise AssertionError('%s is lit: %s' % (why, lit))
        self._same(plain, seen, (0, 52, WIDE, HIGH - 64), 'table' if place == 'table' else '')

    @keyword
    def it_goes_out_when_the_pointer_leaves(self):
        before = os.path.join(SHOTS, 'rows-before-leaving.txt')
        _, lit = self._tour('left', 'table', ['point 600,375', 'say ' + before, 'point 600,620'])
        if 'lit: 2' not in open(before).read(): raise AssertionError('it wasn\'t lit to begin with')
        if lit: raise AssertionError('it is still lit: %s' % (lit,))

    @keyword
    def it_follows(self, what):
        """Only one is lit at a time: the app has one background, which is where the pointer is."""
        first, last = (os.path.join(SHOTS, 'rows-%s-first.txt' % what), 'followed-' + what)
        if what == 'the-page-drawn-again':
            # A press turns the table's order around, under a pointer that stays.
            steps, env, place, at = ['say ' + first] + ['say ' + first + '.x'] * 4, {'PLASMA_CLICKS': '3000 %d 1' % self._kind('TURN')}, 'table', (600, 375)
        else:
            # A low window, whose page is longer than it is high. Not by a whole row, as the next one would be in the same place.
            steps, env, place, at = ['say ' + first] + ['say ' + first + '.x'] * 4, {'PLASMA_CLICKS': '3500 0 30'}, 'table', (500, 375)
            steps = ['size 720x400', 'point %d,%d' % at] + steps
            _, lit = self._tour(last, place, steps, **env)
            return self._one(first, lit, at, True)
        seen, lit = self._tour(last, place, ['point %d,%d' % at] + steps, **env)
        self._one(first, lit, at, False)

    def _one(self, first, lit, at, moved):
        was = [l for l in open(first).read().splitlines() if l.startswith('lit: ')][0][5:].split()
        logger.info('lit first: %s, then: %s' % (was, lit))
        if not was or not lit: raise AssertionError('nothing is lit')
        if not (lit[1] <= at[1] < lit[1] + lit[3]): raise AssertionError('what is lit isn\'t under the pointer: %s' % (lit,))
        if moved and [int(n) for n in was] == list(lit): raise AssertionError('the page didn\'t move under the pointer')

    @keyword
    def a_long_list_that_scrolls_takes_no_lit_row_along(self):
        """It scrolls with no event for the app, as by a trackpad, after the last thing the tour was told. So the picture says it."""
        p, lit = self._lit('scrolled-alone', 'list', (500, 300), settle=6, DYLD_INSERT_LIBRARIES=helper('later.m', False), LATER='scroll')
        if not lit: raise AssertionError('nothing was lit to begin with')
        x, (y, h) = lit[0] + 3, (lit[1], lit[3])
        ground = p.ground(lit[0], 60, lit[2], HIGH - 80)
        runs, begun = [], None
        # From below the page's title, whose letters aren't rows.
        for i in range(int(140 * p.scale), int((HIGH - 20) * p.scale)):
            on = p.at(x, (i + 0.5) / p.scale) != ground
            if on and begun is None: begun = i
            if not on and begun is not None:
                runs.append((begun / p.scale, i / p.scale))
                begun = None
        runs = [r for r in runs if r[1] - r[0] > 5]
        logger.info('lit before: %s; after: %s' % (lit, runs))
        if len(runs) != 1: raise AssertionError('%d rows are lit: %s' % (len(runs), runs))
        a, b = runs[0]
        if not a <= 300 < b or abs(b - a - h) > 8: raise AssertionError('what is lit isn\'t the row under the pointer: %s' % (runs[0],))
        if abs((a + b) / 2 - (y + h / 2)) < 3: raise AssertionError('the list didn\'t scroll')

    def _kind(self, name):
        source = open(os.path.join(HERE, '..', '..', 'examples', 'tour', 'core', 'tour.blood')).read()
        return int(re.search(r'const %s: u32 = (\d+)' % name, source).group(1))

    @keyword
    def a_lit_row_is_fainter_than_a_chosen_one(self, look, strong='as usual'):
        """And can be seen, and its words read: 4.5 to 1 as Apple asks, and 7 to 1 where more contrast is asked for."""
        options, name = (DARK if look == 'dark' else LIGHT), '%s-%s' % (look, strong.replace(' ', '-'))
        env = dict(DYLD_INSERT_LIBRARIES=helper('voiceover.m', False), PLASMA_CONTRAST='more') if strong == 'more' else {}
        plain, _ = self._tour(name + '-plain', 'table', [], *options, **env)
        side, lit = self._lit(name + '-sidebar', 'table', (100, 238), *options, **env)
        table, line = self._lit(name + '-table', 'table', (600, 375), *options, **env)
        chosen = (12, 130, 216, 24)
        ground, glow, picked = plain.ground(*lit), side.ground(*lit), side.ground(*chosen)
        if (light_of(ground) > 0.5) != (look == 'light'): raise AssertionError('the app isn\'t %s: %s' % (look, ground))
        seen, more = contrast(ground, glow), contrast(ground, picked)
        logger.info('%s: lit %.3f to 1, chosen %.3f to 1' % (name, seen, more))
        if seen < (1.12 if strong == 'more' else 1.05): raise AssertionError('a lit row can hardly be seen: %.3f to 1' % seen)
        if seen >= more: raise AssertionError('a lit row stands out as much as a chosen one: %.3f and %.3f to 1' % (seen, more))
        # The faintest words of a row are its note and its cells.
        behind, least = table.ground(*line), (7 if strong == 'more' else 4.5)
        for what, box in (('title', (280, 372, 120, 16)), ('note', (280, 391, 40, 11))):
            best = max(contrast(r[i:i + 3], behind) for r in table.part(*box) for i in range(0, len(r), 4))
            logger.info('%s: %.1f to 1' % (what, best))
            if best < least: raise AssertionError('the %s of a lit row is hard to read: %.1f to 1' % (what, best))

    @keyword
    def a_long_list_scrolls_smoothly_under_the_pointer(self):
        """As content.robot measures it without one: ten lines a frame from the first to the last, in at most 8 ms of work each."""
        during = os.path.join(SHOTS, 'rows-scrolling.txt')
        if os.path.exists(during): os.remove(during)
        m = Mac(TOUR, '--show', 'list', PLASMA_PACE='1', PLASMA_SCROLL='1', PLASMA_DO='point 500,300; say ' + during)
        try:
            m.says('pace: scrolled', 300)
            said = m.said()
        finally:
            m.close()
        logger.info(said)
        lit = [l for l in open(during).read().splitlines() if l.startswith('lit: ')][0][5:]
        lines, frames, work = (int(n) for n in re.search(r'pace: scrolled (\d+) lines, (\d+) frames, longest \d+ ms, work (\d+) ms', said).groups())
        if not lit: raise AssertionError('no row was lit while it scrolled')
        if lines != 10000 or frames <= 900: raise AssertionError('%d lines in %d frames' % (lines, frames))
        if work > 8: raise AssertionError('a frame took %d ms of work' % work)

    @keyword
    def the_line_around_a_dot_has_its_colour(self, still=False):
        """It turns, so several pictures are looked at."""
        found = []
        for n in range(1 if still else 4):
            p, _ = self._tour('line%s-%d' % ('-still' if still else '', n), 'table', [], settle=0.6 + 0.3 * n, **({'DYLD_INSERT_LIBRARIES': helper('still.m', False)} if still else {}))
            found.append(self._line(p, (827, 387.5), (827, 437.5), still))
        self._judge(found, 60 if still else 120)

    @keyword
    def the_line_goes_with_its_dot_when_the_mac_turns_dark(self):
        """The yellow of a dark window is another one than that of a light one."""
        light, _ = self._tour('line-light', 'table', [], *LIGHT)
        dark, _ = self._tour('line-turned-dark', 'table', [], settle=6, DYLD_INSERT_LIBRARIES=helper('later.m', False), LATER='dark')
        if light_of(dark.ground(300, 60, 600, 500)) > 0.2: raise AssertionError('the tour didn\'t turn dark')
        self._as_its_dot(light, (827, 387.5))
        self._as_its_dot(dark, (827, 387.5))
        if near(light.at(827, 387.5), dark.at(827, 387.5), 4): raise AssertionError('the dot looks the same in both, which proves nothing')

    def _as_its_dot(self, p, at):
        """The purest of the line, to a hair its dot's colour."""
        dot, r = p.at(*at), None
        line = [p.at(at[0] + far / 8 * math.cos(math.radians(t)), at[1] + far / 8 * math.sin(math.radians(t))) for t in range(0, 360, 5) for far in range(60, 100)]
        best = min(line, key=lambda c: max(abs(a - b) for a, b in zip(c, dot)))
        logger.info('the dot is %s, and its line %s' % (dot, best))
        if not near(best, dot, 3): raise AssertionError('the line is %s, and its dot %s' % (best, dot))

    @keyword
    def the_line_around_a_dot_has_its_colour_on_an_iphone(self):
        out = os.path.join(TARGET, 'rows-phone')
        pictures = ['examples/tour/pictures/lake.jpg', 'examples/tour/icon.png']
        run('sh', 'phone/bundle.sh', 'tour.phone', 'tour_main', 'Plasma Tour', 'com.joebad.plasmatour', '1.0', '1', 'sim', 'target/rows-phone', 'examples/tour/icon.png', *pictures)
        phone, found = Phone(), []
        try:
            phone.install(os.path.join(out, 'Plasma Tour.app'), 'com.joebad.plasmatour')
            phone.start('com.joebad.plasmatour', '-PlasmaOpen', 'table')
            phone.shows('rows-iphone', 'Draw it on a Mac')
            for n in range(4):
                time.sleep(0.3)
                path = os.path.join(SHOTS, 'rows-iphone-%d.png' % n)
                phone.picture(path)
                logger.info('<img src="%s" width="300">' % path, html=True)
                p = Picture(path, 402)
                # The yellow ones, which are to do: the first has the line, and the last is as far right, and plain.
                dots = self._dots(p, (255, 204, 0)) or self._dots(p, (255, 214, 10))
                logger.info('yellow: %s' % (dots,))
                if len(dots) != 2: raise AssertionError('there should be two yellow dots: %s' % (dots,))
                found.append(self._line(p, *dots, False))
            run('xcrun', 'simctl', 'ui', phone.id, 'appearance', 'dark')
            time.sleep(3)
            path = os.path.join(SHOTS, 'rows-iphone-dark.png')
            phone.picture(path)
            logger.info('<img src="%s" width="300">' % path, html=True)
            turned = Picture(path, 402)
            if near(turned.at(*dots[0]), p.at(*dots[0]), 4): raise AssertionError('the iPhone didn\'t turn dark')
            self._as_its_dot(p, dots[0])
            self._as_its_dot(turned, dots[0])
        finally:
            phone.close()
        self._judge(found, 120)

    def _dots(self, p, tone):
        """The middles of the dots of a colour, from the top: what is joined, and as full as a circle is."""
        left = {(x, y) for y in range(p.h) for x in range(p.w) if near(p.all[(y * p.w + x) * 4:(y * p.w + x) * 4 + 3], tone, 12)} if p.w * p.h < 5e6 else set()
        out = []
        while left:
            part, todo = [], [left.pop()]
            while todo:
                x, y = todo.pop()
                part.append((x, y))
                for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if q in left:
                        left.remove(q)
                        todo.append(q)
            xs, ys = [q[0] for q in part], [q[1] for q in part]
            w, h = max(xs) - min(xs) + 1, max(ys) - min(ys) + 1
            if 8 * p.scale <= w <= 20 * p.scale and abs(w - h) <= 2 * p.scale and len(part) > 0.7 * w * h:
                out.append(((min(xs) + w / 2) / p.scale, (min(ys) + h / 2) / p.scale))
        return sorted(out, key=lambda d: d[1])

    def _line(self, p, busy, plain, still):
        """From outside the line to the middle of its dot, all around: how wide the line is, and how far from the dot."""
        cx, cy = busy
        dot, wide, gaps = p.at(cx, cy), [], []
        if not near(dot, p.at(*plain)): raise AssertionError('the dot isn\'t like the next one: %s, %s' % (dot, p.at(*plain)))
        # The same size as the one that nobody works on.
        # Counted from its middle to both sides, as far as it goes.
        sizes = []
        for x, y in (busy, plain):
            reach = [next(i for i in range(80) if not near(p.at(x + way * i / 8, y), dot, 60)) for way in (-1, 1)]
            sizes.append(sum(reach) / 8)
        if abs(sizes[0] - sizes[1]) > 1: raise AssertionError('the dot is %s points wide, and the next one %s' % tuple(sizes))
        for turn in range(0, 360, 6):
            ray = ''.join('#' if near(p.at(cx + r / 8 * math.cos(math.radians(turn)), cy + r / 8 * math.sin(math.radians(turn))), dot, 70) else '.' for r in range(112, 0, -1))
            parts = [len(b) / 8 for b in ray.strip('.').replace('.', ' ').split()]
            if ray[0] == '#': raise AssertionError('the line goes on too far at %d degrees: %s' % (turn, ray))
            if len(parts) == 2:
                wide.append(parts[0])
                gaps.append(ray.strip('.').count('.') / 8)
            elif still: raise AssertionError('the line that stands still has a hole at %d degrees: %s' % (turn, ray))
        return wide, gaps

    def _judge(self, found, least):
        wide, gaps = sorted(w for f in found for w in f[0]), sorted(g for f in found for g in f[1])
        if len(wide) < least: raise AssertionError('most of the line is missing: it is at %d places' % len(wide))
        line, gap = wide[len(wide) // 2], gaps[len(gaps) // 2]
        logger.info('the line is %.2f points wide, and %.2f from its dot, at %d places' % (line, gap, len(wide)))
        if not 2.0 <= line <= 3.0: raise AssertionError('the line is %.2f points wide' % line)
        if gap < 1: raise AssertionError('the line touches its dot')
