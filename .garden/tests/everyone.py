"""Uses the tour as somebody does who can't see it well, or reads another language, for everyone.robot. On a Mac and on an
iPhone alike it reads what VoiceOver finds, in the system's own accessibility tree, and presses and types through it. It
measures how easy each text is to read in a picture of the app. Nothing takes the screen, the pointer or the keyboard."""
import os, re, shutil, subprocess, tempfile, threading, time
from collections import namedtuple

from robot.api import logger
from robot.api.deco import keyword, library

from device import HERE, SHOTS, TARGET, Mac, Phone, helper, run, until
from files import files

BUNDLE = 'com.joebad.plasmatour'
ARABIC = ['-AppleLanguages', '(ar)', '-AppleTextDirection', 'YES']  # as System Settings has it once Arabic is chosen
# What the tests call by its English name, as it is in the tour in Arabic: older Gardens can't read a .robot file with these in it.
IN_ARABIC = {
    'All': 'الكل',
    'Left': 'المتبقي',
    'Done': 'تم',
    'Sort by': 'الترتيب حسب',
    'Tasks: Number, going up': 'المهام: الرقم، تصاعديًا',
    'Tasks: Hide Tasks, off': 'المهام: إخفاء المهام، غير مفعّل',
    'Title': 'العنوان',
    'Launch party': 'حفل الإطلاق',
    'Add Guest': 'إضافة ضيف',
    'Name': 'الاسم',
    'Layla Haddad': 'ليلى حداد',
    'Add': 'إضافة',
    'Layla Haddad, guest': 'ليلى حداد, ضيف',
    'Save': 'حفظ',
    'Saved': 'حُفظت',
    'Welcome': 'مرحبًا',
    'Controls': 'عناصر التحكم',
    'Sections': 'أقسام',
    'Drawing': 'رسم',
    'Waiting': 'انتظار',
    'Files': 'ملفات',
    'Writing': 'كتابة',
    'Tabs': 'ألسنة',
    'Form': 'استمارة',
    'Table': 'جدول',
    'Task': 'المهمة',
    'Written': 'مكتوبة',
    'Checked': 'مفحوصة',
    'State': 'الحالة',
    'At Most': 'على الأكثر',
    'At Most: 12 km': 'على الأكثر: 12 كم',
}
PLACES = ['Welcome', 'Controls', 'Table', 'Sections', 'Pictures', 'Drawing', 'Waiting', 'Form', 'Writing', 'Files', 'Tabs']
# What stays as it is in every language: names of things, and what isn't a word.
NAMES = re.compile(r'Plasma|AppKit|UIKit|iPhone|Mac|VoiceOver|Apple|Markdown|EasyMDE|NSTextView|UITextView|ada@example\.com|https?://\S+|\[x\]')

One = namedtuple('One', 'depth kind name value hint box enabled more')
CONTROLS = {'Button', 'RadioButton', 'CheckBox', 'TextField', 'TextArea', 'SearchField', 'SecureTextField', 'TextView', 'PopUpButton', 'Slider', 'Incrementor',
            'Stepper', 'Switch', 'DateTimeArea', 'DatePicker', 'MenuButton', 'Image', 'Link', 'Heading'}
FIELDS = {'TextField', 'TextArea', 'SearchField', 'SecureTextField', 'TextView'}


def box(text):
    return tuple(float(n) for n in text.split())


class OnMac:
    """The tour in its bundle, which says which languages it has."""
    where, wide = 'mac', 700

    def __init__(self, *options, program='', **env):
        self.app = Mac(program or os.path.join(TARGET, 'everyone', 'Plasma Tour.app', 'Contents', 'MacOS', 'Plasma Tour'), *options, takes=True,
                       DYLD_INSERT_LIBRARIES=os.path.join(TARGET, 'voiceover.dylib'), **env)
        until('the tour', lambda: 'AXWindow' in self.ask('tree'), 20)

    def ask(self, what):
        n = self.app.said().count('\nEND ') + self.app.said().startswith('END ')
        self.app.p.stdin.write((what + '\n').encode())
        self.app.p.stdin.flush()
        until('an answer to ' + what, lambda: self.app.said().count('\nEND ') > n, 20)
        said = self.app.said()
        # Without what the app says by itself right after it.
        return re.match(r'(?s).*?\nEND \w+', said[said.rindex('BEGIN '):]).group(0)

    def tree(self):
        out = []
        for l in self.ask('tree').split('\n'):
            if l.startswith('AX\t'):
                _, depth, role, title, about, value, actions, at, on, sub = l.split('\t')
                # VoiceOver says what an element is described as, or else its title. Words are their own name.
                name = about or title or (value if role in ('AXStaticText', 'AXHeading') else '')
                out.append(One(int(depth), role[2:], name, value, '', box(at), on == '1', sub))
        return out

    def does(self, what):
        # Further down a page is more of it, which VoiceOver comes to as it goes on.
        for _ in range(5):
            if self.ask(what).rstrip().endswith('yes'):
                return True
            self.ask('scroll')
            time.sleep(0.3)
        return False

    def go(self, place):
        # Settings is a view of its own, without the sidebar.
        if not self.ask('press ' + place).rstrip().endswith('yes'):
            assert self.does('press Tour'), 'VoiceOver finds no way to the tour'
            time.sleep(0.5)
            assert self.does('press ' + place), 'VoiceOver finds no %r' % place
        time.sleep(0.5)

    def look(self, tone, strong):
        assert self.does('look ' + tone)
        time.sleep(0.5)

    def picture(self, path):
        self.app.picture(path)

    def page(self, all):
        """What is under the toolbar, which AppKit dims in a window behind others, and where the window is."""
        window = all[0].box
        top = next(e.box for e in all if e.kind == 'Toolbar')
        scroll = [e.box for e in all if e.kind == 'ScrollArea']
        inside = lambda e: e.box[1] >= top[1] + top[3] and any(within(e.box, s) for s in scroll)
        return [e for e in all if inside(e)], window

    def down(self, window):
        self.ask('scroll')

    def close(self):
        self.app.close()
        os.remove(self.app.log)


class OnIPhone:
    where, wide = 'iphone', 300

    def __init__(self, phone, reader, options):
        self.phone, self.reader, self.options = phone, reader, options
        self.start()

    def start(self, place='welcome'):
        assert self.reader.ask('\t'.join(['open -PlasmaOpen', place, *self.options])) == 'yes'
        time.sleep(0.5)

    def tree(self):
        out = []
        for l in self.reader.ask('tree').split('\n'):
            depth, kind, name, value, hint, chosen, at, on = l.split('\t')
            out.append(One(int(depth), kind, name, value, hint, box(at), on == '1', chosen))
        return out

    def does(self, what):
        return self.reader.ask(what) == 'yes'

    def go(self, place):
        self.start(place.lower())

    def look(self, tone, strong):
        run('xcrun', 'simctl', 'ui', self.phone.id, 'increase_contrast', 'enabled' if strong else 'disabled')
        run('xcrun', 'simctl', 'ui', self.phone.id, 'appearance', tone)
        # The screen fades into its new look, later on a busy Mac: what is measured has to be still, and as asked.
        small, last, end = os.path.join(tempfile.gettempdir(), 'plasma-look-%d.png' % os.getpid()), None, time.time() + 20
        while time.time() < end:
            time.sleep(0.7)
            self.phone.picture(small)
            now = shades(small)
            if now == last and (sum(now) / len(now) < 110) == (tone == 'dark'):
                break
            last = now
        os.remove(small)

    def picture(self, path):
        self.phone.picture(path)

    def page(self, all):
        """What is between the bars, which are glass and UIKit's own."""
        screen = all[0].box
        top = max([e.box[1] + e.box[3] for e in all if e.kind == 'NavigationBar'] or [0])
        foot = min([e.box[1] for e in all if e.kind == 'TabBar'] or [screen[3]])
        # What slides sideways goes on beside the screen.
        return [e for e in all if e.box[1] >= top and e.box[1] + e.box[3] <= foot and e.box[0] >= 0 and e.box[0] + e.box[2] <= screen[2]], screen

    def down(self, screen):
        x, _, wide, high = screen
        self.does('drag %d %d\t%d %d' % (x + wide - 8, high * 0.6, x + wide - 8, high * 0.4))

    def close(self):
        pass


def shades(path):
    """How light a picture is, in a row of spots down its middle."""
    import Quartz as Q
    image = Q.CGImageSourceCreateImageAtIndex(Q.CGImageSourceCreateWithURL(Q.CFURLCreateFromFileSystemRepresentation(None, path.encode(), len(path.encode()), False), None), 0, None)
    small = Q.CGBitmapContextCreate(None, 8, 32, 8, 8, Q.CGColorSpaceCreateDeviceGray(), 0)
    Q.CGContextDrawImage(small, Q.CGRectMake(0, 0, 8, 32), image)
    return list(bytes(Q.CGDataProviderCopyData(Q.CGImageGetDataProvider(Q.CGBitmapContextCreateImage(small)))))


def within(a, b):
    return a[0] >= b[0] - 1 and a[1] >= b[1] - 1 and a[0] + a[2] <= b[0] + b[2] + 1 and a[1] + a[3] <= b[1] + b[3] + 1


class Talk:
    """What reader.swift does in the simulator, a line at a time."""

    def __init__(self, phone, app):
        self.folder, self.n = tempfile.mkdtemp(prefix='plasma-reader-'), 0
        out = os.path.join(self.folder, 'reader')
        run('sh', os.path.join(HERE, 'reader.sh'), out, self.folder, app)
        self.log = open(os.path.join(self.folder, 'log'), 'w')
        self.p = subprocess.Popen(['xcodebuild', 'test-without-building', '-xctestrun', os.path.join(out, 'reader.xctestrun'), '-destination', 'id=' + phone.id,
                                   '-derivedDataPath', os.path.join(self.folder, 'data')], stdout=self.log, stderr=subprocess.STDOUT)

    def ask(self, what):
        self.n += 1
        with open(os.path.join(self.folder, 'ask'), 'a') as f:
            f.write(what + '\n')
        path = os.path.join(self.folder, 'answer-%d' % self.n)

        def answered():
            if self.p.poll() is not None:
                with open(self.log.name) as f:
                    raise AssertionError('the reader ended at %r: %s' % (what, f.read()[-1500:]))
            return os.path.exists(path)
        until('an answer to ' + what, answered, 90)
        with open(path) as f:
            return f.read()

    def close(self):
        with open(os.path.join(self.folder, 'ask'), 'a') as f:
            f.write('quit\n')
        try:
            self.p.wait(30)
        except subprocess.TimeoutExpired:
            self.p.kill()
        shutil.rmtree(self.folder, ignore_errors=True)


@library(scope='SUITE')
class everyone:
    def __init__(self):
        self.phone = self.reader = self.app = None
        self.at, self.contrast, self.arabic = '', '', False
        self.given, self.was, self.last = None, None, 0

    @keyword
    def the_tour_is_ready_on_a_mac(self):
        # PLASMA_READY is set while writing tests: then they can run side by side on what is built.
        if os.environ.get('PLASMA_READY'):
            return self._tools()
        run('blood', 'build', 'tour.mac.main', '-o', 'target/tour-mac')
        out = os.path.join(TARGET, 'everyone')
        pictures = ['examples/tour/pictures/lake.jpg', 'examples/tour/pictures/moves.gif', 'examples/tour/icon.png']
        run('sh', 'mac/bundle.sh', 'target/tour-mac', 'Plasma Tour', 'com.joebad.plasma.tour', '1.0', '1', '.plasma-tour', out, 'examples/tour/icon.png', *pictures, env={**os.environ, 'PLASMA_LANGUAGES': 'ar'})
        # The same sandbox, but without the hardened runtime, which keeps this test's helper out.
        run('codesign', '-s', '-', '--force', '--entitlements', os.path.join(out, 'Plasma Tour-mac-work', 'sandbox.entitlements'), '--generate-entitlement-der', os.path.join(out, 'Plasma Tour.app'))
        run('xcrun', '--sdk', 'macosx', 'clang', '-framework', 'AppKit', '-framework', 'ApplicationServices', '-framework', 'AVKit', '-framework', 'AVFoundation', '-framework', 'CoreMedia', '-fobjc-arc', '-dynamiclib', os.path.join(HERE, 'voiceover.m'), '-o', os.path.join(TARGET, 'voiceover.dylib'))
        self._tools()

    @keyword
    def the_tour_is_ready_on_an_iphone(self):
        # The phone starts while the app is built.
        got = []
        t = threading.Thread(target=lambda: got.append(Phone()))
        t.start()
        out, app = 'target/everyone-phone', os.path.join(TARGET, 'everyone-phone', 'Plasma Tour.app')
        pictures = ['examples/tour/pictures/lake.jpg', 'examples/tour/pictures/moves.gif', 'examples/tour/icon.png']
        if not os.environ.get('PLASMA_READY'):
            run('sh', 'phone/bundle.sh', 'tour.phone', 'tour_main', 'Plasma Tour', BUNDLE, '1.0', '1', 'sim', out, 'examples/tour/icon.png', *pictures, env={**os.environ, 'PLASMA_LANGUAGES': 'ar'})
        self._tools()
        t.join()
        assert got, 'no simulated iPhone'
        self.phone = got[0]
        self.phone.install(app, BUNDLE)
        self.reader = Talk(self.phone, app)

    def _tools(self):
        os.makedirs(SHOTS, exist_ok=True)
        tool = os.path.join(TARGET, 'contrast-' + str(os.getpid()))
        run('xcrun', '--sdk', 'macosx', 'swiftc', '-O', os.path.join(HERE, 'contrast.swift'), '-o', tool)
        self.contrast = tool

    @keyword
    def close_everything(self):
        self.close_the_tour()
        if self.reader:
            self.reader.close()
        if self.phone:
            self.phone.close()
        if self.given:
            shutil.rmtree(self.given.made, ignore_errors=True)
        if self.contrast and os.path.exists(self.contrast):
            os.remove(self.contrast)

    @keyword
    def open_the_tour(self, language='English', contrast='as usual', motion='as usual'):
        self.close_the_tour()
        self.arabic = language == 'Arabic'
        options = ARABIC if self.arabic else []
        if self.phone:
            run('xcrun', 'simctl', 'spawn', self.phone.id, 'defaults', 'write', 'com.apple.Accessibility', 'ReduceMotionEnabled', '-bool', 'YES' if motion == 'less' else 'NO')
        self.app = OnIPhone(self.phone, self.reader, options) if self.phone else OnMac(*options, PLASMA_CONTRAST=contrast, PLASMA_MOTION=motion)

    @keyword
    def open_the_tour_with(self, *names):
        """On a Mac, on the page that shows what somebody gave: as many pictures and videos as there are names, made here."""
        self.close_the_tour()
        self.given = self.given or files()
        # Its own program: the packaged one may read only what somebody picked.
        self.app = OnMac('--show', 'files', program=os.path.join(TARGET, 'tour-mac'), PLASMA_FILES='\n'.join(self.given._file(n) for n in names), PLASMA_DO='choose Actions/Add Files')
        self.voiceover_says('%d given' % len(names))

    def _box(self, name):
        found = [e.box for e in self.app.tree() if e.name == name]
        assert found, 'VoiceOver finds no %r' % name
        return found[0]

    @keyword
    def side_by_side_are(self, wide, *counts):
        """With the window as wide as that, the pictures called Step 1.png and so on stand in lines of so many."""
        assert self.app.does('size %sx560' % wide)

        def lines():
            top = [self._box('Step %d.png' % (i + 1))[1] for i in range(sum(map(int, counts)))]
            return [top.count(y) for y in sorted(set(top))]
        until('lines of %s, not %s' % (counts, lines()), lambda: lines() == list(map(int, counts)), 10)

    @keyword
    def the_window_is(self, wide, high):
        assert self.app.does('size %sx%s' % (wide, high))
        time.sleep(0.5)

    @keyword
    def the_page_is_scrolled_to_its_end(self):
        before = self._box('Step 1.png')
        for _ in range(4):
            self.app.ask('scroll')
            time.sleep(0.3)
        assert self._box('Step 1.png') != before, 'the page doesn\'t scroll, so this would prove nothing'

    @keyword
    def side_by_side_are_in_sight(self, count):
        """All of them are within what shows of the page."""
        def seen():
            page, _ = self.app.page(self.app.tree())
            return sum(any(e.name == 'Step %d.png' % (i + 1) for e in page) for i in range(int(count)))
        until('%s pictures in sight, not %d' % (count, seen()), lambda: seen() == int(count), 10)

    @keyword
    def the_tour_does_by_itself(self, place, *steps):
        """On an iPhone, from that page: each step a moment after the one before. `wait 7` is seven moments in which nothing happens."""
        steps = [s for x in steps for s in (['wait'] * int(x.split()[1]) if x.startswith('wait ') else [x])]
        assert self.reader.ask('\t'.join(['open -PlasmaOpen', place, '-PlasmaEdit', ';;'.join(steps), *self.app.options])) == 'yes'

    @keyword
    def remember_where_is(self, name):
        self.was = self._box(name)

    @keyword
    def is_where_it_was(self, name):
        until('%s where it was, %s' % (name, self.was), lambda: self._box(name) == self.was, 10)

    def _in_sight(self, name):
        """Where the window or the screen is, and where it is, scrolled to if need be: out of sight it would stand still in any picture."""
        for _ in range(12):
            all = self.app.tree()
            page, window = self.app.page(all)
            found = [e.box for e in page if e.name == name]
            if found: return window, found[0]
            self.app.down(window)
            time.sleep(0.8)
        raise AssertionError('%s never comes all in sight. It is at %s' % (name, [e.box for e in all if e.name == name]))

    def _frames(self, name):
        """How many different pictures of it there are within a second and a half."""
        whole, part = (os.path.join(tempfile.gettempdir(), 'plasma-moves-%d%s' % (os.getpid(), x)) for x in ('.png', '.bmp'))
        seen = set()
        # The first answer is the app's window or the screen, which the picture is of.
        window, at = self._in_sight(name)
        for _ in range(6):
            self.app.picture(whole)
            wide = int(re.search(r'pixelWidth: (\d+)', run('sips', '-g', 'pixelWidth', whole)).group(1))
            n = wide / window[2]
            run('sips', '--cropToHeightWidth', str(int(at[3] * n) - 4), str(int(at[2] * n) - 4), '--cropOffset', str(int((at[1] - window[1]) * n) + 2), str(int((at[0] - window[0]) * n) + 2), '-s', 'format', 'bmp', whole, '--out', part)
            with open(part, 'rb') as f: seen.add(f.read())
            time.sleep(0.25)
        for x in (whole, part): os.remove(x)
        self.frames = seen
        return len(seen)

    @keyword
    def it_moves(self, name):
        until('%s that moves' % name, lambda: self._frames(name) > 2, 20)

    @keyword
    def it_stands_still(self, name):
        until('%s that stands still' % name, lambda: self._frames(name) == 1, 20)
        self.still = self.frames

    @keyword
    def it_stands_where_it_stood(self, name):
        """The same picture as when it last stood still, after something was over it or the page was drawn again."""
        until('%s as it stood' % name, lambda: self._frames(name) == 1 and self.frames == self.still, 20)

    def _film(self, what='now'):
        said = re.findall(r'^FILM (.*)$', self.app.ask('film ' + what), re.M)
        assert said, 'there is no video'
        return box(said[0])

    @keyword
    def the_video_plays(self):
        self._film('play')
        until('a video that plays', lambda: self._film()[0] > 1, 20)

    @keyword
    def the_video_goes_on(self, where):
        """It fills the page's width, the window or the screen, and plays on from where it was."""
        before, began = self.last or self._film()[0], time.time()
        now = self._film()
        at, rate, wide, high, window, tall, screen, screens = now
        assert rate == 1 and before <= at <= before + 30, 'at %s seconds and rate %s, after %s seconds' % (at, rate, before)
        fits = {'in the page': wide < window - 100, 'in the window': abs(wide - window) < 2 and high > tall * 0.75, 'on the screen': wide == window == screen and tall == screens and high > tall * 0.9}
        assert fits[where], '%s: the video is %s by %s, its window %s by %s and the screen %s by %s' % ((where,) + now[2:])
        self.last = at

    @keyword
    def open_the_tour_at(self, place, contrast='as usual'):
        """In the tour that is open, if one is. A Mac app is told of more contrast as it starts."""
        if not self.app:
            self.open_the_tour(contrast=contrast)
        if self.at != place:
            self.app.go(place)
            self.at = place

    @keyword
    def close_the_tour(self):
        if self.app:
            self.app.close()
            self.app, self.at = None, ''

    def _keep(self, name):
        path = os.path.join(SHOTS, 'everyone-%s-%s.png' % (self.app.where, name))
        self.app.picture(path)
        logger.info('<img src="%s" width="%d">' % (path, self.app.wide), html=True)
        return path

    def _page(self, place):
        """An iPhone is told which page to open by its English name; on a Mac it is chosen in the sidebar."""
        return place if self.phone else self._called([place])[0]

    def _called(self, names):
        """What these are called in the language the tour is open in."""
        return [IN_ARABIC[n] for n in names] if self.arabic else list(names)

    def _find(self, name, kinds=None):
        for e in self.app.tree():
            if name in (e.name, e.value) and (not kinds or e.kind in kinds):
                return e

    # VoiceOver.

    @keyword
    def everything_has_a_name(self):
        """On every page: all that can be pressed or filled in, each picture, and the page itself as a heading. And nothing that only decorates is said."""
        faults, count = [], 0
        for place in PLACES + ['Settings']:
            self.app.go(place)
            all = self.app.tree()
            page, _ = self.app.page(all)
            for i, e in enumerate(all):
                # A date's own stepper is part of the date, which has a name.
                if e.kind == 'Incrementor' and all[i - 1].kind == 'DateTimeArea':
                    continue
                # The arrows of a scroller or a stepper, and the window's own buttons, have a name by what they are.
                if e.kind in CONTROLS and not e.more.startswith('AX') and e.box[2] * e.box[3] > 0:
                    count += 1
                    if not e.name.strip():
                        faults.append('%s: a %s at %s has no name' % (place, e.kind, e.box))
            if self.app.where == 'mac':
                if not any(e.kind == 'Heading' and e.name == place for e in all):
                    faults.append('%s: its title is no heading' % place)
                side = next(i for i, e in enumerate(all) if e.kind == 'Splitter')
                for e in all[:side]:
                    if e.kind == 'Image':
                        faults.append('%s: the sidebar says the picture %r beside its words' % (place, e.name))
            elif not any(e.kind == 'StaticText' and e.name == place for e in all):
                faults.append('%s: nothing says where this is' % place)
            # A picture is said only for what it shows.
            shown = {'Pictures': ['A lake between mountains at sunset', "The tour's icon"]}.get(place, [])
            said = [e.name for e in page if e.kind == 'Image']
            if place == 'Pictures' and not set(said) & set(shown) or place in ('Controls', 'Settings', 'Files') and said:
                faults.append('%s: the pictures said are %s' % (place, said))
        logger.info('%d controls, pictures and headings' % count)
        assert count > 100, 'only %d were found' % count
        assert not faults, '\n'.join(faults)

    @keyword
    def voiceover_goes_to(self, place):
        self.app.go(self._page(place))

    @keyword
    def voiceover_presses(self, *names):
        for n in self._called(names):
            assert self.app.does('press ' + n), 'VoiceOver finds no %r to press. It finds: %s' % (n, sorted({e.name for e in self.app.tree() if e.name}))
            time.sleep(0.5)

    @keyword
    def a_limit_is_dragged(self, name, start, to, most, how='slowly'):
        """By its knob, from one value to another of `most`, as a mouse or a finger does it, and let go."""
        phone = self.phone is not None
        name, = self._called((name,))
        for _ in range(8):
            all = self.app.tree()
            page, _ = self.app.page(all)
            found = [e for e in page if e.kind == 'Slider' and e.name.startswith(name + ':')]
            if found:
                break
            # It is further down the page.
            if phone:
                wide, high = all[0].box[2:]
                assert self.app.does('drag %d %d\t%d %d' % (wide / 2, high * 0.65, wide / 2, high * 0.35))
            else:
                self.app.ask('scroll')
            time.sleep(0.5)
        assert found, 'there is no limit %r in sight, but %s' % (name, [(e.kind, e.name, e.box) for e in all if e.kind == 'Slider'])
        x, y, wide, high = found[0].box
        assert high > wide, '%r lies on its side: %s' % (name, found[0].box)
        # The knob's middle stays half a knob from either end.
        knob = 18 if phone else 10
        at = lambda n: y + high - knob - (high - 2 * knob) * float(n) / float(most)
        logger.info('%s: %s, from %d to %d' % (name, found[0].box, at(start), at(to)))
        assert self.app.does('%s %d %d\t%d %d' % ('flick' if phone and how == 'fast' else 'drag', x + wide / 2, at(start), x + wide / 2, at(to)))
        time.sleep(0.5)

    @keyword
    def the_knob_of_a_limit_is_at(self, name, value, most):
        """Where the system has it, which isn't what the page says if it stayed where it was let go."""
        name, = self._called((name,))
        found = [e for e in self.app.tree() if e.kind == 'Slider' and e.name.startswith(name + ':')]
        assert found, 'there is no limit %r' % name
        said = str(found[0].value)
        n = float(re.sub(r'[^0-9.]', '', said))
        # An iPhone says it as a part of a hundred.
        is_at = n / 100 * float(most) if '%' in said else n
        assert abs(is_at - float(value)) < 0.1, 'the knob of %s is at %s, not at %s' % (found[0].name, said, value)

    @keyword
    def voiceover_turns(self, name, way):
        """A slider, `up` or `down`, as VoiceOver does it on a Mac."""
        for e in self.app.tree():
            if e.kind == 'Slider' and e.name.startswith(name + ':'):
                assert self.app.does('%s %s' % ({'up': 'more', 'down': 'less'}[way], e.name)), 'VoiceOver can\'t turn %r %s' % (e.name, way)
                time.sleep(0.5)
                return
        raise AssertionError('VoiceOver finds no %r to turn' % name)

    @keyword
    def swipe_over(self, name, way):
        assert self.app.does('swipe %s\t%s' % (name, way)), 'no %r to swipe over' % name
        time.sleep(0.7)

    @keyword
    def turn_the_iphone(self, way):
        assert self.app.does('turn ' + way)
        time.sleep(1.5)

    @keyword
    def fills_the_screen(self, name):
        """It is what an iPhone shows: its middle is the screen's, and it is nearly as wide."""
        until, seen = time.time() + 6, None
        while time.time() < until:
            all = self.app.tree()
            x, _, wide, _ = all[0].box
            seen = [e.box for e in all if e.name == name]
            if any(abs(b[0] + b[2] / 2 - x - wide / 2) < 3 and b[2] > wide * 0.7 for b in seen): return
            time.sleep(0.3)
        raise AssertionError('%r is at %s on a screen %s wide' % (name, seen, wide))

    @keyword
    def voiceover_types(self, name, text):
        name, text = self._called((name, text))
        assert self.app.does('set %s\t%s' % (name, text)), 'VoiceOver finds no field %r' % name
        time.sleep(0.2)

    @keyword
    def a_press_while_a_letter_is_put_together_keeps_both(self, letter, button, shows, without):
        """Half a letter in the filter field of the tour's tasks, then `button`: the page is drawn again for it, the letter stays
        as it stood, and the tasks are narrowed by it."""
        self.phone.start(BUNDLE, '-PlasmaOpen', 'table', helper=helper('letter.m', True), LETTER=letter, PRESS=button)
        self.phone.says('letter: after')
        said = [l for l in self.phone.said().splitlines() if l.startswith('letter: ')]
        print(said)
        assert said == ['letter: before, words %s, put together yes, keyboard yes' % letter, 'letter: after, words %s, put together no, keyboard yes' % letter], said
        self.phone.shows('everyone-iphone-letter', shows, without=[without])

    @keyword
    def voiceover_says(self, *all):
        all, seen = self._called(all), []

        def there():
            seen[:] = [t for e in self.app.tree() for t in (e.name, e.value) if t]
            return [w for w in all if not any(w in t for t in seen)] == []
        try:
            until('words', there, 10)
        except AssertionError:
            raise AssertionError('VoiceOver never says all of %s. It says %s' % (all, seen))

    @keyword
    def keys_are_pressed(self, *keys):
        """On a Mac: each is typed, or is the name of a key."""
        for k in keys:
            assert self.app.ask('key ' + k).rstrip().endswith('yes'), 'no %s' % k

    @keyword
    def voiceover_was_told(self, *all):
        """What the app had VoiceOver say by itself."""
        said = re.findall(r'^ANNOUNCED (.*)$', self.app.app.said(), re.M)
        assert all and not set(all) - set(said), 'VoiceOver was told %s' % said

    @keyword
    def voiceover_does_not_say(self, *all):
        said = [t for e in self.app.tree() for t in (e.name, e.value) if t]
        found = [w for w in self._called(all) if any(w in t for t in said)]
        assert not found, 'VoiceOver says %s' % found

    @keyword
    def fields_say_what_they_are(self, *names):
        fields = [e for e in self.app.tree() if e.kind in FIELDS]
        assert all(f.name for f in fields), 'a field has no name: %s' % fields
        missing = [n for n in names if n not in [f.name for f in fields]]
        assert not missing, '%s are no fields to VoiceOver, which finds %s' % (missing, [(f.kind, f.name) for f in fields])

    @keyword
    def keep_a_picture(self, name):
        self._keep(name)

    # How easy text is to read.

    @keyword
    def text_stands_out(self, place, tone, contrast='as usual'):
        """Each text on the page, by the picture of it: 4.5 to 1 as WCAG and Apple ask, and 7 to 1 with more contrast asked for.
        Large text, of 24 points or more, needs 3 and 4.5."""
        strong = contrast == 'more'
        self.app.look(tone, strong)
        all = self.app.tree() if place != 'List' or self.app.where == 'mac' else None
        path = self._keep('%s-%s%s' % (place.lower(), tone, '-more' if strong else ''))
        page, whole = self.app.page(all)
        # AppKit dims a chosen segment while its window isn't in front, as here, and has its own colours for more contrast.
        if strong:
            page = [e for e in page if e.kind != 'RadioButton']
        buttons = [e for e in all if e.kind == 'Button' and not e.enabled]
        texts = [e for e in page if e.kind in ('StaticText', 'Heading', 'TextField', 'RadioButton', 'PopUpButton') and e.enabled and e.box[2] > 4 and e.box[3] > 8
                 and re.search(r'\w', e.name + e.value + e.hint) and not any(within(e.box, b.box) for b in buttons)]
        # A field's box ends at its edge, which isn't text.
        boxes = [(e.box[0] - whole[0] + 5, e.box[1] - whole[1] + 4, e.box[2] - 10, e.box[3] - 8) if e.kind in ('TextField', 'PopUpButton', 'RadioButton') else
                 (e.box[0] - whole[0], e.box[1] - whole[1], e.box[2], e.box[3]) for e in texts]
        done = subprocess.run([self.contrast, path, str(whole[2])], input='\n'.join('%f %f %f %f' % b for b in boxes) + '\n', capture_output=True, text=True, check=True).stdout.splitlines()
        assert len(done) == len(texts) > 2, '%d texts, %d measured' % (len(texts), len(done))
        faults, lowest = [], 99
        for e, b, l in zip(texts, boxes, done):
            ratio, ink, ground = l.split()
            least = (4.5 if strong else 3) if b[3] >= 28 and e.kind != 'TextField' else 7 if strong else 4.5
            lowest = min(lowest, float(ratio))
            if float(ratio) < least:
                faults.append('%s %r is %s to 1, #%s on #%s, and has to be %s' % (e.kind, e.name or e.value, ratio, ink, ground, least))
        logger.info('%d texts, the faintest %.2f to 1' % (len(texts), lowest))
        assert not faults, '%s, %s, contrast %s: %s' % (place, tone, contrast, '\n'.join(faults))

    # Another language.

    @keyword
    def nothing_is_left_in_english(self, *places):
        faults = []
        for place in places:
            self.app.go(self._page(place))
            for e in self.app.tree():
                for text in (e.name, e.value, e.hint):
                    if re.search(r'[A-Za-z]{2}', NAMES.sub('', text)) and not text.startswith('<AX') and not e.kind == 'Application':
                        faults.append('%s: %s %r' % (place, e.kind, text))
        assert not faults, 'still in English:\n' + '\n'.join(sorted(set(faults)))

    @keyword
    def the_menus_are_in_arabic(self):
        said = [l.split('\t')[2] for l in self.app.ask('menus').split('\n') if l.startswith('MENU\t')]
        logger.info('\n'.join(said))
        left = [t for t in said if re.search(r'[A-Za-z]{2}', NAMES.sub('', t))]
        assert len(said) > 30 and not left, 'of %d titles these are in English: %s' % (len(said), left)

    @keyword
    def runs_from_right_to_left(self, *names):
        """Each of these ends further left than the one before."""
        found, names = [], self._called(names)
        for n in names:
            e = self._find(n)
            assert e, 'no %r' % n
            found.append(e.box[0] + e.box[2])
        assert all(a > b for a, b in zip(found, found[1:])), 'from the right they end at %s' % dict(zip(names, found))
