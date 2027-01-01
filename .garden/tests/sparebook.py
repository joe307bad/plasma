"""Keywords of sparebook.robot: the second app, on a Mac and in a simulated iPhone, and what the App Store asks for."""
import datetime, glob, json, os, plistlib, re, shutil, subprocess, sys, tempfile, tomllib, zoneinfo
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from device import ROOT, SHOTS, TARGET, Mac, Phone, helper, run, until

APP, ID = os.path.join(TARGET, 'sparebook-mac'), 'com.joebad.sparebook'
PHONE_APP = os.path.join(TARGET, 'phone', 'Sparebook.app')
STORE = os.path.join(ROOT, 'examples', 'sparebook', 'store')
BUILT = os.environ.get('SPAREBOOK_BUILT')  # by whoever runs parts of this at the same time
ICON = 'examples/sparebook/icon.png'
# The first day that Plasma counts from is in the year 1; Python counts from there too, from 1.
ZONES = ['Pacific/Kiritimati', 'Pacific/Pago_Pago']  # 25 hours apart, and so never the same day


def day(number):
    """The day a book has by number. Its days are counted from March 1 of the year 0."""
    return datetime.date.fromordinal(number - 305)


def book_in(folder):
    path = os.path.join(folder, 'Library', 'Application Support', 'Sparebook', 'book.json')
    try:
        with open(path) as f:
            return json.load(f)
    except (FileNotFoundError, json.JSONDecodeError):
        return {'things': []}


def expect(what, ok):
    if not ok:
        raise AssertionError(what)


class sparebook:
    ROBOT_LIBRARY_SCOPE = 'SUITE'

    def __init__(self):
        self.phone, self.app, self.homes = None, None, []

    def _home(self):
        self.homes.append(tempfile.mkdtemp(prefix='sparebook-'))
        return self.homes[-1]

    def nothing_that_was_made_stays(self):
        if self.app:
            self.app.close()
        if self.phone:
            self.phone.close()
        for h in self.homes:
            shutil.rmtree(h, ignore_errors=True)

    # On a Mac
    def sparebook_is_built_for_a_mac(self):
        if BUILT:
            return
        run('blood', 'build', 'sparebook.mac.main', '-o', 'target/sparebook-mac')

    def _mac(self, home, *options, do='', **env):
        if self.app:
            self.app.close()
        self.app = Mac(APP, *options, HOME=home, PLASMA_CLIPBOARD='sparebook-test', PLASMA_DO=do, **env)

    def a_mac_keeps_what_is_written_down(self):
        home = self._home()
        last = (datetime.date.today() - datetime.timedelta(days=45)).isoformat()
        self._mac(home, do='choose Actions/Add Thing; type Name=Hood Filter; type Takes=27 × 50; type Where=Kitchen; type Buy At=Corner Shop; choose Actions/Change/Every month; date Last Changed=%s; choose Actions/Save' % last)
        until('the thing in the book', lambda: book_in(home)['things'])
        t = book_in(home)['things'][0]
        expect('it is kept wrong: %s' % t, (t['name'], t['takes'], t['room'], t['shop'], t['every']) == ('Hood Filter', '27 × 50', 'Kitchen', 'Corner Shop', 1))
        expect('changed on %s, not %s' % (day(t['changes'][0]), last), day(t['changes'][0]).isoformat() == last)
        self.app.shows('sparebook-mac-added', 'Hood Filter', '1 due now')
        # Closed and opened again: it is still there, late, and to be bought.
        self._mac(home, '--show', 'shopping')
        self.app.shows('sparebook-mac-shopping', '27', 'For Hood Filter, at Corner Shop', '1 to buy')
        photo = os.path.join(home, 'label.png')
        shutil.copy(os.path.join(ROOT, ICON), photo)
        self._mac(home, '--show', '1', do='choose Actions/Add Photo; choose Actions/Changed Today', PLASMA_FILES=photo)
        until('its photo and the change', lambda: book_in(home)['things'][0]['photo'] and len(book_in(home)['things'][0]['changes']) == 2)
        os.remove(photo)
        # Its copy is its own: what it was made from may go.
        self._mac(home, '--show', '1')
        self.app.shows('sparebook-mac-thing', 'Hood Filter', 'It lasts 45 days on average', 'Photo', without=('Due since',))
        kept = os.path.join(home, 'Library', 'Application Support', 'Sparebook', 'photos', book_in(home)['things'][0]['photo'])
        expect('there is no photo at %s' % kept, os.path.getsize(kept) == os.path.getsize(os.path.join(ROOT, ICON)))
        self._mac(home, '--show', 'shopping')
        self.app.shows('sparebook-mac-bought', 'Nothing to buy', without=('Hood Filter',))

    def a_mac_sets_aside_a_book_it_can_not_read(self):
        home = self._home()
        folder = os.path.join(home, 'Library', 'Application Support', 'Sparebook')
        os.makedirs(folder)
        with open(os.path.join(folder, 'book.json'), 'w') as f:
            f.write('{"things":[{"id":1,"name":"Half a b')
        self._mac(home)
        self.app.shows('sparebook-mac-unreadable', "couldn't be read", 'unreadable-1.json')
        with open(os.path.join(folder, 'unreadable-1.json')) as f:
            expect('the old book changed', f.read() == '{"things":[{"id":1,"name":"Half a b')

    def a_mac_knows_the_day_where_it_is(self):
        """Today is when something was last changed, unless one says otherwise."""
        for zone in ZONES:
            home = self._home()
            before = datetime.datetime.now(zoneinfo.ZoneInfo(zone)).date()
            self._mac(home, TZ=zone, do='choose Actions/Add Thing; type Name=Lamp; choose Actions/Save')
            until('a lamp in %s' % zone, lambda: book_in(home)['things'])
            got, after = day(book_in(home)['things'][0]['changes'][0]), datetime.datetime.now(zoneinfo.ZoneInfo(zone)).date()
            print('In %s it is %s, and the book says %s' % (zone, after, got))
            expect('in %s it is %s, and the book says %s' % (zone, after, got), before <= got <= after)

    # On an iPhone
    def sparebook_is_built_for_an_iphone(self):
        if BUILT:
            return
        run('sh', 'phone/bundle.sh', 'sparebook.phone', 'sparebook_main', 'Sparebook', ID, '1.0', '1', 'sim', 'target/phone', ICON)

    def sparebook_is_on_an_iphone(self):
        self.taps = helper('tap.m', True)
        self.phone = Phone()
        self.phone.install(PHONE_APP, ID)
        self.home = os.path.dirname(self.phone.folder)

    def _tap(self, *steps, open_at='', **env):
        self.phone.start(ID, *(['-PlasmaOpen', open_at] if open_at else []), helper=self.taps, TAPS='\n'.join([*steps, 'SAY=done']), **env)
        self.phone.says('tap: ', 60)
        until('the last tap: %s' % self.phone.said()[-400:], lambda: 'tap: done' in self.phone.said() or 'there is no' in self.phone.said(), 60)
        expect(self.phone.said()[-400:], 'there is no' not in self.phone.said())

    def an_iphone_keeps_what_is_written_down(self):
        self._tap('PRESS=Add Thing', 'FIELD:Name=Hood Filter', 'FIELD:Takes=27 x 50', 'FIELD:Where=Kitchen', 'FIELD:Buy At=Corner Shop', 'PRESS=Save')
        t = book_in(self.home)['things'][-1]
        expect('it is kept wrong: %s' % t, (t['name'], t['takes'], t['room'], t['shop']) == ('Hood Filter', '27 x 50', 'Kitchen', 'Corner Shop'))
        self.phone.shows('sparebook-iphone-added', 'Hood Filter', 'in 3 months')
        self._tap('SAY=again')
        self.phone.shows('sparebook-iphone-again', 'Hood Filter', 'in 3 months')

    def an_iphone_page_follows_what_is_done_in_another_tab(self):
        """The sample's furnace filter is late. Its page stays open under Things while it is changed from Shopping."""
        self._tap('SAY=open', open_at='sample/1')
        self.phone.shows('sparebook-iphone-late', 'Furnace Filter', 'days late')
        self._tap('TAB=1', 'LINE=20:1', 'TAB=0', open_at='sample/1')
        self.phone.shows('sparebook-iphone-changed', 'Furnace Filter', 'Add to Shopping List', without=('days late',))
        # Erased from Settings, its page is gone.
        self._tap('TAB=2', 'LINE=52:0', 'TAB=0', open_at='sample/1')
        self.phone.shows('sparebook-iphone-erased', 'Nothing in the book yet', without=('Furnace Filter is',))

    def an_iphone_photo_goes_to_its_own_thing(self):
        """Another thing is being edited by the time the photo comes: copying one out of iCloud can take that long."""
        photo = os.path.join(self.phone.folder, 'label.png')
        shutil.copy(os.path.join(ROOT, ICON), photo)
        pick = helper('pick.m', True)
        self.phone.start(ID, '-PlasmaOpen', 'sample/1', helper=self.taps + ':' + pick, PICK=photo, PICK_AFTER='6', TAPS='LINE=27:1\nLINE=2:2\nLINE=12:2\nSAY=done')
        folder = os.path.join(self.home, 'Library', 'Application Support', 'Sample')

        def photos():
            with open(os.path.join(folder, 'book.json')) as f:
                return {t['id']: t['photo'] for t in json.load(f)['things'] if t['photo']}
        until('a photo in the book', photos, 40)
        expect('the photo went to %s' % photos(), list(photos()) == [1])
        expect('there is no such file', os.path.exists(os.path.join(folder, 'photos', photos()[1])))

    def an_iphone_knows_the_day_where_it_is(self):
        for zone in ZONES:
            before = datetime.datetime.now(zoneinfo.ZoneInfo(zone)).date()
            self._tap('PRESS=Add Thing', 'FIELD:Name=Lamp in ' + zone, 'PRESS=Save', TZ=zone)
            got = [day(t['changes'][0]) for t in book_in(self.home)['things'] if t['name'] == 'Lamp in ' + zone][0]
            after = datetime.datetime.now(zoneinfo.ZoneInfo(zone)).date()
            expect('in %s it is %s, and the book says %s' % (zone, after, got), before <= got <= after)

    def every_screen_keeps_the_guidelines_on(self, device):
        """Its pictures go to target/shots, and every screen of the sample's is measured at three sizes of text."""
        out = os.path.join(SHOTS, 'sparebook-' + device)
        places = ['things', '1', 'shopping', 'settings', 'ideas', 'add']
        r = subprocess.run(['sh', 'phone/photograph.sh', PHONE_APP, ID, out, *['%s=sample/%s' % (p, p) for p in places]], cwd=ROOT, env={**os.environ, 'DEVICE': device}, capture_output=True, text=True, timeout=900)
        said = [l for l in (r.stdout + r.stderr).splitlines() if 'audit' in l or 'finished' in l or 'problem' in l or 'cut off' in l or 'guideline' in l]
        print('\n'.join(said))
        from robot.api import logger
        for p in places:
            logger.info('<img src="%s/%s.png" width="300">' % (out, p), html=True)
        expect('\n'.join(said)[-1500:] or r.stderr[-800:], r.returncode == 0)
        for size in ['extra-small', 'large', 'accessibility-extra-extra-extra-large']:
            with open(os.path.join(out, 'audit-%s.log' % size)) as f:
                end = re.search(r'audit: finished, (\d+) screens, 0 problems', f.read())
            expect('at %s it measured %s' % (size, end), end and int(end[1]) >= 14)

    # For the App Store
    def the_mac_bundle_asks_for_nothing_it_does_not_need(self):
        self.mac_bundle = os.path.join(TARGET, 'store', 'mac', 'Sparebook.app')
        os.makedirs(os.path.dirname(self.mac_bundle), exist_ok=True)
        run('sh', 'mac/bundle.sh', 'target/sparebook-mac', 'Sparebook', ID, '1.0', '1', '-', 'target/store/mac', ICON, env={**os.environ, 'PLASMA_OFFLINE': '1', 'PLASMA_CATEGORY': 'public.app-category.utilities'})
        may = plistlib.loads(subprocess.run(['codesign', '-d', '--entitlements', '-', '--xml', self.mac_bundle], capture_output=True, check=True).stdout)
        print('The Mac app may: %s' % may)
        expect('it may more than it needs: %s' % may, may == {'com.apple.security.app-sandbox': True, 'com.apple.security.files.user-selected.read-only': True})
        with open(os.path.join(self.mac_bundle, 'Contents', 'Info.plist'), 'rb') as f:
            info = plistlib.load(f)
        expect('its Info.plist is wrong: %s' % info, info['CFBundleIdentifier'] == ID and info['LSApplicationCategoryType'] == 'public.app-category.utilities' and info['ITSAppUsesNonExemptEncryption'] is False)
        self._reasons(os.path.join(self.mac_bundle, 'Contents', 'MacOS', 'Sparebook'), os.path.join(self.mac_bundle, 'Contents', 'Resources'))
        # Packaged like this it runs, and keeps its book in its own container.
        app = Mac(os.path.join(self.mac_bundle, 'Contents', 'MacOS', 'Sparebook'), '--sample')
        try:
            app.shows('sparebook-mac-packaged', 'Furnace Filter', '1 due now')
        finally:
            app.close()

    def the_iphone_bundle_is_made_for_a_real_one(self):
        run('sh', 'phone/bundle.sh', 'sparebook.phone', 'sparebook_main', 'Sparebook', ID, '1.0', '1', 'device', 'target/store/phone', ICON)
        app = os.path.join(TARGET, 'store', 'phone', 'Sparebook.app')
        with open(os.path.join(app, 'Info.plist'), 'rb') as f:
            info = plistlib.load(f)
        asks = [k for k in info if k.endswith('UsageDescription')]
        expect('its Info.plist is wrong: %s' % info, info['CFBundleIdentifier'] == ID and info['CFBundleSupportedPlatforms'] == ['iPhoneOS'] and info['UIDeviceFamily'] == [1, 2] and info['ITSAppUsesNonExemptEncryption'] is False and not asks)
        self._reasons(os.path.join(app, 'Sparebook'), app)

    def _reasons(self, program, folder):
        """Apple wants a reason for these in the privacy manifest: developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api"""
        wants = {'FileTimestamp': r'_(f?stat|lstat|fstatat|getattrlist(bulk|at)?|fgetattrlist)$', 'SystemBootTime': r'_mach_absolute_time$|systemUptime', 'DiskSpace': r'_f?statv?fs$|volumeAvailableCapacity|systemFreeSize', 'ActiveKeyboards': r'activeInputModes', 'UserDefaults': r'NSUserDefaults'}
        with open(os.path.join(folder, 'PrivacyInfo.xcprivacy'), 'rb') as f:
            told = plistlib.load(f)
        named = {t['NSPrivacyAccessedAPIType'].replace('NSPrivacyAccessedAPICategory', '') for t in told['NSPrivacyAccessedAPITypes']}
        words = run('nm', '-u', program).splitlines() + run('strings', '-', program, errors='replace').splitlines()
        uses = {k for k, pattern in wants.items() if any(re.search(pattern, w) for w in words)}
        print('%s uses %s, and its manifest gives a reason for %s' % (program, sorted(uses), sorted(named)))
        expect('no reason is given for %s' % sorted(uses - named), uses <= named)
        expect('it says that it tracks or collects', not told['NSPrivacyTracking'] and not told['NSPrivacyCollectedDataTypes'])

    def the_texts_fit_and_the_page_they_name_is_on_the_site(self):
        with open(os.path.join(STORE, 'listing.toml'), 'rb') as f:
            t = tomllib.load(f)
        for name, most in {'name': 30, 'subtitle': 30, 'promotional': 170, 'description': 4000, 'keywords': 100, 'review_notes': 4000}.items():
            size = len(t[name].encode()) if name == 'keywords' else len(t[name])
            print('%s: %d of %d' % (name, size, most))
            expect('%s has %d of %d characters' % (name, size, most), 0 < size <= most)
        expect('the keywords repeat the name', 'sparebook' not in t['keywords'])
        with open(os.path.join(ROOT, 'examples', 'sparebook', 'core', 'sparebook.blood')) as f:
            page = re.search(r'PAGE: str = "([^"]+)"', f.read())[1]
        expect('the app links to %s' % page, t['support_url'] == page and t['privacy_url'].startswith(page))
        out = os.path.join(TARGET, 'store', 'site')
        run('blood', 'build', 'site.main', '-o', 'target/site-tool')
        run(os.path.join(TARGET, 'site-tool'), out)
        with open(os.path.join(out, 'sparebook', 'index.html')) as f:
            html = f.read()
        expect('the page has no part about privacy', 'id="privacy"' in html and 'Sparebook collects nothing' in html)

    def the_pictures_have_sizes_that_apple_takes(self):
        """developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications"""
        for kind, size in {'iphone': (1206, 2622), 'ipad': (2064, 2752), 'mac': (2880, 1800)}.items():
            all_ = sorted(glob.glob(os.path.join(STORE, 'pictures', kind + '-*.png')))
            expect('there are %d pictures for %s' % (len(all_), kind), 3 <= len(all_) <= 10)
            for p in all_:
                got = tuple(int(n) for n in re.findall(r'pixel(?:Width|Height): (\d+)', run('sips', '-g', 'pixelWidth', '-g', 'pixelHeight', p)))
                expect('%s is %s' % (p, got), got == size)
                from robot.api import logger
                logger.info('<img src="%s" width="300">' % p, html=True)
        icon = run('sips', '-g', 'pixelWidth', '-g', 'pixelHeight', os.path.join(ROOT, ICON))
        expect(icon, 'pixelWidth: 1024' in icon and 'pixelHeight: 1024' in icon)
