"""Files that somebody gives the tour, for files.robot: on a Mac chosen, dropped and pasted, on an iPhone from Photos and from
Files, each through the system's own picker; and videos that play."""
import os, plistlib, shutil, subprocess, tempfile, time

import AppKit
from robot.api.deco import keyword, library

from device import HERE, TARGET, Mac, Phone, helper, run, words

BUNDLE = 'com.joebad.plasmatour'
FILES, CHOOSE, PHOTOS, BROWSE = 10, 38, 39, 40  # examples/tour/core/tour.blood
NOTHING_ELSE = {'com.apple.security.app-sandbox', 'com.apple.security.network.client', 'com.apple.security.files.user-selected.read-only',
                'com.apple.security.temporary-exception.files.home-relative-path.read-write'}


@library(scope='SUITE')
class files:
    def __init__(self):
        self.phone, self.open, self.made = None, [], tempfile.mkdtemp(prefix='plasma-files-')
        self.board = AppKit.NSPasteboard.pasteboardWithName_('plasma-test-%d' % os.getpid())

    # What is given.

    def _file(self, name):
        path = os.path.join(self.made, name)
        if os.path.exists(path):
            return path
        os.makedirs(os.path.dirname(path), exist_ok=True)
        if name.endswith(('.mov', '.mp4')):
            run('swift', os.path.join(HERE, 'movie.swift'), path, '60' if 'long' in name else '6', '320')
        elif name.endswith('.png'):
            with open(path, 'wb') as f:
                f.write(bytes(self._picture(os.path.basename(os.path.dirname(name)) or 'Alone').representationUsingType_properties_(AppKit.NSBitmapImageFileTypePNG, {})))
        else:
            with open(path, 'w') as f:
                f.write('Only words\n')
        return path

    def _picture(self, words):
        """A picture that says something, so that it can be read off the page."""
        image = AppKit.NSImage.alloc().initWithSize_((320, 120))
        image.lockFocus()
        AppKit.NSColor.whiteColor().set()
        AppKit.NSRectFill(((0, 0), (320, 120)))
        AppKit.NSString.stringWithString_('LOOK ' + words).drawAtPoint_withAttributes_((20, 40), {AppKit.NSFontAttributeName: AppKit.NSFont.systemFontOfSize_(36)})
        image.unlockFocus()
        return AppKit.NSBitmapImageRep.imageRepWithData_(image.TIFFRepresentation())

    # The Mac.

    @keyword
    def the_tour_is_on_a_mac(self):
        run('blood', 'build', 'tour.mac.main', '-o', 'target/tour-mac')

    def _mac(self, *options, program=None, how='', **env):
        more = dict(DYLD_INSERT_LIBRARIES=helper('give.m', False), GIVE=how, PLASMA_CLIPBOARD=self.board.name()) if how else {}
        m = Mac(program or os.path.join(TARGET, 'tour-mac'), *options, **more, **env)
        self.open.append(m)
        if how:
            m.says('give: ready')
        return m

    def _on_board(self, *paths):
        self.board.clearContents()
        self.board.writeObjects_([AppKit.NSURL.fileURLWithPath_(p) for p in paths])

    @keyword
    def a_mac_takes_what_is_chosen(self):
        m = self._mac('--show', 'files', PLASMA_FILES='\n'.join((self._file('Chosen/one.png'), self._file('notes.txt'))), PLASMA_DO='choose Actions/Add Files')
        # What can't be shown is said, over the page that has the rest.
        m.shows('mac-files-refused', "Some files can't be shown", "notes.txt isn't a picture or a video")
        m.close()
        m = self._mac('--show', 'files', PLASMA_FILES=self._file('Chosen/one.png') + '\n' + self._file('notes.txt'), PLASMA_DO='choose Actions/Add Files; answer')
        m.shows('mac-files-chosen', 'LOOK Chosen', 'one.png', '1 given', without=['notes.txt'])

    @keyword
    def a_mac_takes_what_is_dropped(self):
        # On another page: the app goes to where it shows them.
        m = self._mac('--show', 'welcome', how='drop')
        self._on_board(self._file('Dropped/two.png'), self._file('notes.txt'))
        m.tell()
        m.says('give: drop 1')
        m.shows('mac-files-dropped-refused', "notes.txt isn't a picture or a video")
        m.close()
        m = self._mac('--show', 'welcome', how='drop')
        self._on_board(self._file('Dropped/two.png'))
        m.tell()
        m.shows('mac-files-dropped', 'LOOK Dropped', 'two.png', '1 given')

    @keyword
    def a_mac_takes_what_is_pasted(self):
        m = self._mac('--show', 'files', how='paste')
        self._on_board(self._file('Pasted/three.png'))
        m.tell()
        m.shows('mac-files-pasted', 'LOOK Pasted', 'three.png', '1 given')
        m.close()
        # Part of the screen that was copied is no file yet.
        m = self._mac('--show', 'files', how='paste')
        self.board.clearContents()
        self.board.setData_forType_(self._picture('Copied').TIFFRepresentation(), 'public.tiff')
        m.tell()
        m.shows('mac-files-copied', 'LOOK Copied', 'Pasted.png', '1 given')
        m.close()
        # Words are for a field: nothing is taken.
        m = self._mac('--show', 'files', how='paste')
        self.board.clearContents()
        self.board.setString_forType_('Only words', 'public.utf8-plain-text')
        m.tell()
        m.says('give: paste')
        m.shows('mac-files-words', 'Yours to give')

    @keyword
    def a_packaged_app_reads_what_was_picked_and_no_more(self):
        out = os.path.join(TARGET, 'files')
        run('sh', 'mac/bundle.sh', 'target/tour-mac', 'Plasma Tour', 'com.joebad.plasma.tour', '1.0', '1', '.plasma-tour', out, 'examples/tour/icon.png')
        app = os.path.join(out, 'Plasma Tour.app')
        told = subprocess.run(['codesign', '-d', '--entitlements', '-', '--xml', app], capture_output=True, check=True).stdout
        got = plistlib.loads(told[told.index(b'<?xml'):])
        print(got)
        assert set(got) == NOTHING_ELSE and got['com.apple.security.files.user-selected.read-only'] is True, got
        # The same sandbox, but without the hardened runtime, which keeps this test's helper out.
        run('codesign', '-s', '-', '--force', '--entitlements', os.path.join(out, 'Plasma Tour-mac-work', 'sandbox.entitlements'), '--generate-entitlement-der', app)
        # In the home folder, as the sandbox lets every app read the folders for temporary files.
        own = tempfile.mkdtemp(prefix='.plasma-files-', dir=os.path.expanduser('~'))
        try:
            for how in ('drop', 'not picked'):
                path = shutil.copy(self._file('Mine/five.png'), os.path.join(own, how.replace(' ', '-') + '.png'))
                program = os.path.join(app, 'Contents', 'MacOS', 'Plasma Tour')
                if how == 'drop':
                    m = self._mac('--show', 'files', program=program, how='drop')
                    self._on_board(path)
                    m.tell()
                    m.shows('mac-files-packaged', 'LOOK Mine', '1 given')
                else:
                    m = self._mac('--show', 'files', program=program, PLASMA_FILES=path, PLASMA_DO='choose Actions/Add Files')
                    m.shows('mac-files-packaged-not-picked', 'not-picked.png', '1 given', without=['LOOK'])
                m.close()
        finally:
            shutil.rmtree(own, ignore_errors=True)

    @keyword
    def a_mac_plays_a_video(self):
        m = self._mac('--show', 'files', how='play', PLASMA_FILES=self._file('film.mov'), PLASMA_DO='choose Actions/Add Files')
        m.shows('mac-video', 'SECOND 1', 'film.mov')
        m.tell()
        m.says('give: play 1')
        m.shows('mac-video-plays', 'SECOND 6')

    # The iPhone.

    @keyword
    def the_tour_is_on_an_iphone(self):
        run('sh', 'phone/bundle.sh', 'tour.phone', 'tour_main', 'Plasma Tour', BUNDLE, '1.0', '1', 'sim', 'target/phone', 'examples/tour/icon.png', 'examples/tour/pictures/lake.jpg', 'examples/tour/pictures/moves.gif', 'examples/tour/icon.png')
        self.phone = Phone()
        self.phone.install(os.path.join(TARGET, 'phone', 'Plasma Tour.app'), BUNDLE)
        self.lib = helper('pick.m', True)

    def _phone_file(self, name):
        to = os.path.join(self.phone.folder, 'given', name)
        os.makedirs(os.path.dirname(to), exist_ok=True)
        shutil.copy(self._file(name), to)
        return to

    def _pick(self, kind, *names):
        """Opens the system's picker, which then waits for `_tell('go')`."""
        self._tell('')
        self.phone.start(BUNDLE, '-PlasmaOpen', 'files', '-PlasmaClicks', '1500 %d 0' % kind, helper=self.lib, PICK='\n'.join(self._phone_file(n) for n in names), PICK_TOLD=os.path.join(self.phone.folder, 'told.txt'))
        self.phone.says('pick: up')

    def _tell(self, what):
        """`go` picks, and a number takes the page down to there."""
        with open(os.path.join(self.phone.folder, 'told.new'), 'w') as f:
            f.write(str(what))
        os.replace(os.path.join(self.phone.folder, 'told.new'), os.path.join(self.phone.folder, 'told.txt'))

    @keyword
    def an_iphone_asks_where_from(self):
        self.phone.start(BUNDLE, '-PlasmaOpen', 'files', '-PlasmaClicks', '1500 %d 0' % CHOOSE)
        self.phone.shows('iphone-files-asks', 'Add Files', 'Photos', 'Files', 'Cancel')

    @keyword
    def an_iphone_takes_what_is_picked_in_photos(self):
        # Two that have the same name, as Photos may well give.
        copies = lambda: {os.path.join(at, f) for at, _, all in os.walk(self.phone.folder) for f in all if f.endswith('.png') and '/given/' not in at}
        before = copies()
        self._pick(PHOTOS, 'Red/same.png', 'Blue/same.png')
        self.phone.shows('iphone-files-photos', 'Collections')
        self._tell('go')
        self.phone.says('pick: Photos, 2')
        self.phone.shows('iphone-files-from-photos', 'LOOK Red', '2 given', without=['Collections'])
        self._tell(9000)
        self.phone.shows('iphone-files-from-photos-end', 'LOOK Blue')
        # What Photos handed over goes once it was told; the app has copies, each in a folder of its own.
        kept = copies() - before
        assert len(kept) == 2 and len({os.path.basename(k) for k in kept}) == 1, kept

    @keyword
    def an_iphone_keeps_the_order(self, name, *picked):
        """Picked in this order in Photos; the page shows them in it, without what never came. Each picture says which folder it
        is from, as Photos has names of its own for files."""
        self._pick(PHOTOS, *picked)
        self._tell('go')
        self.phone.says('pick: Photos, %d' % len(picked))
        self.phone.says('pick: numbered')
        says = lambda p: 'LOOK ' + p.split('/')[0]
        come = [says(p) for p in picked if not p.startswith('Gone/')]
        self.phone.shows('iphone-files-' + name, '%d given' % len(come), come[0], without=come[1:] + ['LOOK Gone'])
        # The page goes down slowly, as each picture nearly fills the screen.
        order, look = [], os.path.join(self.made, 'look.png')
        for down in range(200, 2001, 200):
            self._tell(down)
            time.sleep(1)
            self.phone.picture(look)
            seen = words(look)
            assert 'LOOK Gone' not in seen, seen
            order += sorted((n for n in come if n in seen and n not in order), key=seen.index)
        assert order == come, order
        self._tell(9000)
        self.phone.shows('iphone-files-%s-end' % name, come[-1], without=come[:1] + ['LOOK Gone'])

    @keyword
    def an_iphone_takes_what_is_picked_in_files(self):
        self._pick(BROWSE, 'Shelf/four.png', 'notes.txt')
        self.phone.shows('iphone-files-browse', 'Recents')
        self._tell('go')
        self.phone.says('pick: Files, 2')
        self.phone.shows('iphone-files-refused', "Some files can't be shown", "notes.txt isn't a picture", 'OK')
        self._pick(BROWSE, 'Shelf/four.png')
        self._tell('go')
        self.phone.says('pick: Files, 1')
        self.phone.shows('iphone-files-from-files', 'LOOK Shelf', 'four.png', '1 given', without=['Recents'])

    @keyword
    def an_iphone_stays_as_it_was_if_nothing_is_picked(self):
        for kind, name in ((PHOTOS, 'Photos'), (BROWSE, 'Files')):
            self._pick(kind)
            self._tell('go')
            self.phone.says('pick: %s, 0' % name)
            self.phone.shows('iphone-files-none-' + name.lower(), 'Yours to give', 'Add Files', without=['Collections', 'Recents'])

    @keyword
    def an_iphone_plays_a_video(self):
        given = '\n'.join(self._phone_file(n) for n in ('film.mov', 'film.webm'))
        start = lambda more: self.phone.start(BUNDLE, '-PlasmaOpen', 'files', '-PlasmaFiles', given, '-PlasmaClicks', '1500 %d 0%s' % (PHOTOS, more))
        start('')
        self.phone.shows('iphone-video', 'Play film.mov', 'film.webm, to watch on a Mac')
        start(', 1500 play 0')
        self.phone.shows('iphone-video-plays', 'SECOND 6')

    @keyword
    def an_iphone_app_asks_no_leave_to_see_photos(self):
        with open(os.path.join(TARGET, 'phone', 'Plasma Tour.app', 'Info.plist'), 'rb') as f:
            asks = [k for k in plistlib.load(f) if k.endswith('UsageDescription')]
        assert not asks, asks

    @keyword
    def apps_that_are_open_close(self):
        while self.open:
            self.open.pop().close()

    @keyword
    def nothing_that_was_made_stays(self):
        self.apps_that_are_open_close()
        self.board.releaseGlobally()
        shutil.rmtree(self.made, ignore_errors=True)
        if self.phone:
            self.phone.close()
