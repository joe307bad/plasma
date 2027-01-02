"""An editor that fills its page, in the tour's Tabs, for filled.robot. Where everything is comes from the system's own tree of
elements, as in everyone.py, which this goes on from. Nothing takes the screen, the pointer or the keyboard."""
import os, re, time

from robot.api import logger
from robot.api.deco import keyword, library

from device import SHOTS, TARGET, Mac, run, until
from everyone import OnMac, everyone, within

LINES = 60
TOO_MUCH = '\\n'.join('Line %d' % n for n in range(1, LINES + 1))
BUTTON, LEFT = 'Mark All Done', ' left'
TOUR_ID = 'com.joebad.plasmatour'
# What a page has below its last line, and beside it.
EDGE = 40


@library(scope='SUITE')
class filled(everyone):
    def _at(self, place, **env):
        """A Mac app of its own, with the pages and the window the test asks for."""
        self.close_the_tour()
        self.app = OnMac('--show', place, **env)

    def _now(self):
        """Once everything stands still: where the page, the editor, its text and the line below it are."""
        last = None
        for _ in range(30):
            all = self.app.tree()
            seen = self._parts(all)
            if seen and seen == last: return seen
            last = seen
            time.sleep(0.3)
        raise AssertionError('it never stands still, or something is missing: %s' % (last or sorted({(e.kind, e.name) for e in all}),))

    def _parts(self, all):
        on = lambda *kinds, name: [e.box for e in all if e.kind in kinds and (e.name or e.value) == name]
        button = on('Button', name=BUTTON)
        words = [e.box for e in all if e.kind == 'StaticText' and re.fullmatch(r'\d+' + LEFT, e.value or e.name or '')]
        text = [(i, e) for i, e in enumerate(all) if e.kind in ('TextArea', 'TextView') and e.name == 'Notes']
        if not (button and words and text): return None
        i, e = text[-1]
        if self.app.where == 'mac':
            # A text that is longer than its editor is said as long as it is: what shows of it is what it scrolls in.
            scrolls = [o for o in all[:i] if o.kind == 'ScrollArea' and o.depth < e.depth]
            page, editor = max(scrolls, key=lambda o: o.box[2] * o.box[3]).box, scrolls[-1].box
            window = all[0].box
            page = (page[0], page[1], page[2], window[1] + window[3] - page[1])
        else:
            screen = all[0].box
            top = max(o.box[1] + o.box[3] for o in all if o.kind == 'NavigationBar')
            keys = [o.box[1] for o in all if o.kind == 'Keyboard']
            # Above its keys is the line of words that it suggests, which is no element of its own: 45 points.
            foot = min([k - 45 for k in keys] + [o.box[1] for o in all if o.kind == 'TabBar'] + [screen[3]])
            page, editor = (0, top, screen[2], foot - top), e.box
        return {'page': page, 'editor': editor, 'button': button[-1], 'words': words[-1]}

    def _fills(self, name):
        """The editor has the page's width and the height that is left, and the line below it is in sight at the page's end."""
        now = self._now()
        self._keep('filled-' + name)
        logger.info('%s: %s' % (name, now))
        page, editor, button, words = (now[k] for k in ('page', 'editor', 'button', 'words'))
        for what, at in (('the editor', editor), ('the button', button), ('the words beside it', words)):
            assert within(at, page), '%s isn\'t in sight: %s, in %s' % (what, at, page)
        end = lambda b: b[1] + b[3]
        assert end(page) - end(button) <= EDGE, 'room is left below the button: %s' % now
        assert 0 <= button[1] - end(editor) <= 60, 'the button isn\'t right below the editor: %s' % now
        assert page[2] - editor[2] <= 2 * EDGE, 'the editor isn\'t as wide as the page: %s' % now
        return now

    @keyword
    def the_editor_follows_the_window(self, *sizes):
        """The same window, one size after another. What the window gets higher or wider, the editor gets, and nothing else."""
        self._at('tabs')
        seen = []
        for size in sizes:
            assert self.app.ask('size ' + size).rstrip().endswith('yes')
            wide, high = (int(n) for n in size.split('x'))
            until('a window of ' + size, lambda: self.app.tree()[0].box[2:] == (wide, high), 10)
            seen.append(((wide, high), self._fills(size)['editor']))
        for (a, before), (b, after) in zip(seen, seen[1:]):
            for n in (0, 1):
                got, due = after[2 + n] - before[2 + n], b[n] - a[n]
                assert abs(got - due) <= 2, 'the window went from %s to %s, and the editor from %s to %s' % (a, b, before, after)

    @keyword
    def a_long_text_leaves_the_button_in_sight(self):
        """The editor is as large as with a short text."""
        if self.phone:
            self.open_the_tour()
            self.app.go('Tabs')
            # Typing brings the keyboard, so the short text is typed too.
            assert self.app.does('set Notes\tShort')
            short = self._fills('iphone-short')
            assert self.app.does('set Notes\t' + TOO_MUCH)
        else:
            self._at('tabs')
            short = self._fills('mac-short')
            self._at('tabs', PLASMA_DO='type Notes=' + TOO_MUCH)
        until('the long text', lambda: 'Line %d' % LINES in ''.join(e.value for e in self.app.tree() if e.kind in ('TextArea', 'TextView')), 20)
        long = self._fills(self.app.where + '-long')
        # A point more or less is how it was rounded.
        assert all(abs(a - b) <= 1 for k in short for a, b in zip(short[k], long[k])), 'a long text moves things: %s, %s' % (short, long)

    @keyword
    def a_low_window_scrolls(self, size):
        """What doesn't fit is further down, whole, and lies on nothing."""
        self._at('tabs')
        assert self.app.ask('size ' + size).rstrip().endswith('yes')
        wide, high = (int(n) for n in size.split('x'))
        until('a window of ' + size, lambda: self.app.tree()[0].box[3] == high, 10)
        now = self._now()
        self._keep('filled-low')
        assert now['editor'][3] >= 100, 'the editor is too low to write in: %s' % now
        self._apart(now)
        for _ in range(3): self.app.ask('scroll'); time.sleep(0.3)
        now = self._now()
        self._keep('filled-low-end')
        assert within(now['button'], now['page']) and within(now['words'], now['page']), 'scrolling doesn\'t lead to the button: %s' % now
        self._apart(now)

    def _apart(self, now):
        assert now['button'][1] >= now['editor'][1] + now['editor'][3], 'the button lies on the editor: %s' % now

    @keyword
    def what_was_typed_stays_over_another_tab(self, text):
        phone = self.phone is not None
        if phone:
            self.open_the_tour()
            self.app.go('Tabs')
        else:
            self._at('tabs')
        assert self.app.does('set Notes\t' + text)
        time.sleep(0.5)
        for tab, there in (('Details', False), ('Notes', True)):
            assert self.app.does('press ' + tab), 'VoiceOver finds no tab %r' % tab
            until('the tab ' + tab, lambda: any(e.kind in ('TextArea', 'TextView') for e in self.app.tree()) == there, 10)
            self._chosen(tab)
            self._keep('filled-%s-%s' % (self.app.where, tab.lower()))
        value = [e.value for e in self.app.tree() if e.kind in ('TextArea', 'TextView')][0]
        assert text in value, 'it says %r' % value

    def _chosen(self, name):
        """Of the tabs, this one and no other is chosen, and VoiceOver says so."""
        def one():
            all = [e for e in self.app.tree() if e.kind in ('RadioButton', 'Button') and e.name in ('Notes', 'Details')]
            return len(all) == 2 and [e.name for e in all if (e.value == '1' if self.app.where == 'mac' else e.more == 'selected')] == [name]
        until('%r as the chosen tab' % name, one, 10)

    @keyword
    def start_over_waits_for_the_first_key(self):
        """It can't be pressed until something was typed, and brings the text back that was there. Then it waits again."""
        phone = self.phone is not None
        if phone:
            self.open_the_tour()
            self.app.go('Tabs')
        else:
            self._at('tabs')
        says = lambda: [e.value for e in self.app.tree() if e.kind in ('TextArea', 'TextView')][0]
        ready = lambda: [e.box[2] > 0 and e.enabled for e in self.app.tree() if e.kind == 'Button' and e.name == 'Start Over'] == [True]
        before = says()
        assert not ready(), 'it can be pressed before anything was typed'
        self._keep('filled-%s-unchanged' % self.app.where)
        assert self.app.does('set Notes\tMine')
        until('Start Over to wake up', ready, 10)
        self._keep('filled-%s-changed' % self.app.where)
        assert 'Mine' in says()
        assert self.app.does('press Start Over')
        until('the text from before', lambda: says() == before and not ready(), 10)
        self._keep('filled-%s-again' % self.app.where)

    @keyword
    def the_tabs_are_used_with_the_keyboard(self):
        """Tab leads to them, the arrows go from one to the other, and the space bar chooses. In a text Tab is a letter, so
        Control and Tab lead out of it, as everywhere on a Mac."""
        self._at('tabs', PLASMA_KEYS='all')
        self._chosen('Notes')
        for _ in range(20):
            if 'Segment' in self.app.ask('code 48\tcontrol'): break
        else:
            raise AssertionError('the Tab key never leads to the tabs')
        self._keep('filled-keyboard')
        self.app.ask('code 124'); self.app.ask('code 49')
        self._chosen('Details')
        self._keep('filled-keyboard-details')

    @keyword
    def an_ordinary_editor_is_as_high_in_every_window(self, high, *sizes):
        """Its text and its tools together."""
        for size in sizes:
            self._at('writing')
            assert self.app.ask('size ' + size).rstrip().endswith('yes')
            until('a window of ' + size, lambda: self.app.tree()[0].box[3] == int(size.split('x')[1]), 10)
            self._keep('filled-ordinary-' + size)
            all = self.app.tree()
            i = [i for i, e in enumerate(all) if e.kind == 'TextArea' and e.name == 'Notes'][0]
            text = [o for o in all[:i] if o.kind == 'ScrollArea' and o.depth < all[i].depth][-1].box
            bold = [e.box for e in all if e.name == 'Bold'][0]
            count = [e.box for e in all if (e.value or '').startswith('lines: ')][0]
            got = count[1] + count[3] - bold[1]
            logger.info('%s: %s' % (size, got))
            assert abs(got - float(high)) <= 12, 'in a window of %s it is %s high' % (size, got)

    @keyword
    def it_ends_above_the_keyboard(self):
        """While somebody types, and above the tab bar before and after."""
        self.open_the_tour()
        self.app.go('Tabs')
        before = self._fills('iphone-before')
        assert self.app.does('set Notes\tA thought')
        assert until('the keyboard', lambda: [e for e in self.app.tree() if e.kind == 'Keyboard'], 10)
        during = self._fills('iphone-typing')
        assert during['page'][3] < before['page'][3] - 150, 'no keyboard took any room: %s, %s' % (before, during)
        assert self.app.does('press ' + BUTTON), 'the button can\'t be pressed while somebody types'
        self.voiceover_says('0 left')

    @keyword
    def a_low_screen_scrolls(self):
        """An iPhone on its side, with the keyboard up: the button is further down, whole, and lies on nothing."""
        self.open_the_tour()
        self.app.go('Tabs')
        try:
            assert self.app.does('turn sideways')
            now = self._now()
            self._keep('filled-iphone-sideways')
            self._apart(now)
            assert self.app.does('press ' + BUTTON), 'the button can\'t be reached'
            self.voiceover_says('0 left')
            now = self._now()
            self._keep('filled-iphone-sideways-end')
            assert within(now['button'], now['page']), 'the button isn\'t in sight: %s' % now
            self._apart(now)
        finally:
            self.app.does('turn upright')

    @keyword
    def the_largest_text_fits(self, size):
        """The page comes to rest, and its buttons are whole, apart, and can be pressed. Before the page is asked anything, the app
        itself is watched: a layout that never ends takes all of a processor and more memory each second, so it is ended."""
        ui = lambda value: run('xcrun', 'simctl', 'ui', self.phone.id, 'content_size', value)
        self.open_the_tour()
        ui(size)
        try:
            run('xcrun', 'simctl', 'terminate', self.phone.id, TOUR_ID)
            pid = run('xcrun', 'simctl', 'launch', self.phone.id, TOUR_ID, '-PlasmaOpen', 'tabs').split()[-1]
            self._comes_to_rest(pid)
            self.app.go('Tabs')
            now = self._now()
            self._keep('filled-iphone-' + size)
            self._apart(now)
            for name in ('Start Over', BUTTON):
                assert any(e.kind == 'Button' and e.name == name for e in self.app.tree()), 'there is no button %r' % name
            over = [e.box for e in self.app.tree() if e.kind == 'Button' and e.name == 'Start Over'][-1]
            wide, done = now['page'][2], now['button']
            for b in (over, done, now['words']): assert b[0] >= 0 and b[0] + b[2] <= wide + 1, 'it is cut off at the side: %s, of %s' % (b, wide)
            # Side by side there is room for both only up to the largest ordinary size.
            if size.startswith('accessibility'): assert over[1] + over[3] <= done[1] + 1, 'the buttons aren\'t below each other: %s, %s' % (over, done)
            else: assert over[0] + over[2] <= done[0] + 1, 'the buttons lie on each other: %s, %s' % (over, done)
            assert self.app.does('press ' + BUTTON), 'the button can\'t be reached'
            self.voiceover_says('0 left')
            self._keep('filled-iphone-%s-end' % size)
        finally:
            ui('large')

    def _comes_to_rest(self, pid):
        """Two seconds in which it does next to nothing, within twenty."""
        def used():
            said = run('ps', '-o', 'time=,rss=', '-p', pid).split()
            assert int(said[1]) < 1500000, 'the page takes %s KB of memory' % said[1]
            return sum(float(n) * 60 ** i for i, n in enumerate(reversed(said[0].split(':'))))
        last, still = used(), 0
        try:
            for _ in range(20):
                time.sleep(1)
                now = used()
                still = still + 1 if now - last < 0.2 else 0
                if still == 2: return
                last = now
            raise AssertionError('the page never comes to rest: it used %.0f seconds of a processor' % last)
        except AssertionError:
            run('xcrun', 'simctl', 'terminate', self.phone.id, TOUR_ID)
            raise

    @keyword
    def each_page_gives_the_editor_its_own_height(self):
        """Two pages have an editor called notes, which is kept from one to the other, with its text."""
        self._at('tabs')
        before = self._fills('before-writing')
        for _ in range(2):
            assert self.app.does('press Writing')
            until('the other page', lambda: not any(e.name == BUTTON for e in self.app.tree()), 10)
            time.sleep(0.5)
            self._keep('filled-writing')
            all = self.app.tree()
            i = [i for i, e in enumerate(all) if e.kind == 'TextArea' and e.name == 'Notes'][0]
            text = [o for o in all[:i] if o.kind == 'ScrollArea' and o.depth < all[i].depth][-1].box
            assert 300 <= text[3] <= 400, 'on a page of its own height the text is %s high' % text[3]
            assert self.app.does('press Tabs')
            until('the page it fills', lambda: any(e.name == BUTTON for e in self.app.tree()), 10)
            now = self._fills('after-writing')
            assert now == before, 'it was %s, and now is %s' % (before, now)

    @keyword
    def its_menu_item_waits_with_it(self):
        """What VoiceOver and the keyboard reach in the menu bar is as on the page."""
        first, last = (os.path.join(SHOTS, 'filled-menu-%s.txt' % n) for n in ('first', 'last'))
        for f in (first, last):
            if os.path.exists(f): os.remove(f)
        # Not the one in a bundle, which may write nowhere but in its own folder.
        m = Mac(os.path.join(TARGET, 'tour-mac'), '--show', 'tabs', PLASMA_DO='say %s.0; say %s; type Notes=Mine; say %s.0; say %s' % (first, first, last, last))
        try:
            until('the menus', lambda: os.path.exists(last) and os.path.getsize(last), 20)
        finally:
            m.close()
        item = lambda f: [l for l in open(f).read().splitlines() if l.startswith('menu ') and 'Start Over' in l]
        logger.info('%s, then %s' % (item(first), item(last)))
        assert len(item(first)) == 1 and item(first)[0].endswith('(dimmed)'), 'before anything was typed: %s' % item(first)
        assert len(item(last)) == 1 and 'dimmed' not in item(last)[0], 'once something was typed: %s' % item(last)

    @keyword
    def a_toast_leaves_the_buttons_free(self):
        """The one that stays until somebody dismisses it: the tour's second Sync fails."""
        if self.phone:
            self.open_the_tour()
        else:
            self._at('tabs')
        go = lambda place: self.app.go(place) if self.phone else self.app.does('press ' + place)
        go('Tabs')
        free = self._fills(self.app.where + '-no-toast')
        there = lambda name: [e.box for e in self.app.tree() if e.kind == 'Button' and e.name == name]
        if self.phone: self.open_the_tour()
        go('Table')
        for n in range(2):
            until('Sync', lambda: self.app.does('press Sync'), 15)
            if n == 0: time.sleep(5)
        until('the toast', lambda: there('Dismiss'), 15)
        if self.phone:
            # Starting it at a page would take the toast away: back to the list, and on from there.
            assert self.app.does('press Back') or self.app.does('press Tour'), 'there is no way back'
            time.sleep(1)
            assert self.app.does('press Tabs')
        else: go('Tabs')
        until('the page', lambda: there(BUTTON), 10)
        time.sleep(1)
        dismiss = there('Dismiss')[0]
        now = self._fills(self.app.where + '-toast')
        assert now == free, 'the toast moves the page: %s, %s' % (free, now)
        # Its button is in the middle of a toast of 44 points.
        end = dismiss[1] + dismiss[3] / 2 + 22
        assert end <= min(now['button'][1], now['words'][1]), 'the toast, which ends at %s, lies over the buttons: %s' % (end, now)
        assert self.app.does('press ' + BUTTON)
        until('nothing left', lambda: '0' + LEFT in ' '.join(e.value or e.name or '' for e in self.app.tree()), 10)
