"""Part of the screen is recorded by the tour, for record.robot. film.m is what is dragged over and what the screen shows."""
import glob, os, re, shutil, signal, subprocess, sys, tempfile, time

from robot.api import logger
from robot.api.deco import keyword, library

from device import HERE, SHOTS, TARGET, Mac, all_in, helper, run, until, words

RECORD, ALLOW = 43, 46  # examples/tour/core/tour.blood
PART = (200, 200, 401, 300)


@library(scope='SUITE')
class record:
    def __init__(self):
        self.open, self.made = [], tempfile.mkdtemp(prefix='plasma-record-')

    @keyword
    def the_tour_can_record(self):
        run('blood', 'build', 'tour.mac.main', '-o', 'target/tour-mac')
        self.lib = helper('film.m', False)

    def _start(self, area=' '.join(map(str, PART)), film='seconds', clicks='', **env):
        self.at = tempfile.mkdtemp(dir=self.made)
        m = Mac(os.path.join(TARGET, 'tour-mac'), '--show', 'files', DYLD_INSERT_LIBRARIES=self.lib, TMPDIR=self.at, AREA=area, FILM=film,
                PLASMA_CLICKS='1000 %d 0%s' % (RECORD, clicks), **env)
        self.open.append(m)
        return m

    def _film(self):
        """The one video that was made: its path, how wide and high it is, and how many seconds and pictures it has."""
        made = glob.glob(self.at + '/*.mov')
        assert len(made) == 1, made
        say = lambda what: run('ffprobe', '-v', 'error', '-show_entries', what, '-of', 'default=nw=1:nk=1', made[0]).split()
        wide, high, count = map(int, say('stream=width,height,nb_frames'))
        kinds = say('stream=codec_type')
        assert kinds == ['video'], kinds  # no sound
        seconds = float(say('format=duration')[0])
        logger.info('%d bytes, %dx%d, %.1f s, %d pictures' % (os.path.getsize(made[0]), wide, high, seconds, count))
        return made[0], wide, high, seconds, count

    def _windows(self, m):
        import Quartz as Q
        return [w for w in Q.CGWindowListCopyWindowInfo(Q.kCGWindowListOptionAll, 0) if w['kCGWindowOwnerPID'] == m.p.pid and w['kCGWindowLayer'] == -1 and w.get('kCGWindowIsOnscreen')]

    def _see(self, path):
        logger.info('<img src="%s" width="500">' % path, html=True)

    @keyword
    def a_part_is_recorded(self):
        import AppKit
        veil = os.path.join(SHOTS, 'mac-record-choose.png')
        m = self._start(VEIL=veil)
        m.says('pointer crosshair')
        m.says('covers nothing')  # in a test nobody's screen is covered
        m.says('leaves out 2 windows')
        screen = AppKit.NSScreen.screens()[0]
        x, y, w, h = PART
        scale = screen.backingScaleFactor()
        m.says('records %d %d %d %d as %dx%d, at most 15 a second, without sound' % (x, screen.frame().size.height - y - h, w, h, int(w * scale / 2) * 2, int(h * scale / 2) * 2))
        m.shows('mac-record-goes-on', 'Recording part of the screen', 'Stop')
        self._see(veil)
        # A line around the part, outside it, and the button, which is no part of it either.
        marks = self._windows(m)
        boxes = sorted((w_['kCGWindowBounds'] for w_ in marks), key=lambda b: -b['Height'])
        assert len(boxes) == 2 and boxes[0]['Width'] == w + 6 and boxes[0]['Height'] == h + 6 and boxes[1]['Y'] >= boxes[0]['Y'] + boxes[0]['Height'], boxes
        time.sleep(3)
        panel = min(marks, key=lambda w_: w_['kCGWindowBounds']['Height'])
        shot = os.path.join(SHOTS, 'mac-record-stop.png')
        run(sys.executable, os.path.join(HERE, 'photograph.py'), str(m.p.pid), shot, str(panel['kCGWindowNumber']))
        self._see(shot)
        said = words(shot)
        assert all_in(['Stop Recording'], said) and re.search(r'\b0:\d\d\b', said), said
        m.tell()
        m.says('presses Stop Recording')
        m.shows('mac-record-made', 'It is below', '1 given', 'SECOND 1')
        until('no marks', lambda: not self._windows(m), 5)
        _, wide, high, seconds, count = self._film()
        assert (wide, high) == (int(w * scale / 2) * 2, int(h * scale / 2) * 2) and seconds > 3 and count > seconds * 4, (wide, high, seconds, count)

    @keyword
    def a_still_screen_is_recorded_in_full(self):
        m = self._start(film='still')
        m.says('records ')
        time.sleep(6)
        m.tell()
        m.shows('mac-record-still', 'It is below')
        assert 5 < self._film()[3] < 9

    @keyword
    def thinking_better_of_it_records_nothing(self, area):
        m = self._start(area=area)
        m.says('pointer crosshair')
        time.sleep(1.5)
        m.shows('mac-record-not', 'Record Part of Screen', without=['Recording part', 'Nothing was recorded'])
        assert 'records' not in m.said() and not glob.glob(self.at + '/*.mov') and not self._windows(m), m.said()
        m.close()

    @keyword
    def leave_is_missing(self):
        m = self._start(ALLOWED='no', clicks=', 1500 %d 0' % ALLOW)
        m.shows('mac-record-leave', 'macOS has to allow this app', 'Open System Settings')
        m.says('plasma: asks to record the screen')
        assert 'pointer' not in m.said() and not glob.glob(self.at + '/*.mov'), m.said()

    @keyword
    def what_goes_wrong_is_said(self):
        m = self._start(film='refused')
        m.shows('mac-record-refused', 'Nothing was recorded: The stream failed to start')
        assert not glob.glob(self.at + '/*.mov')
        m.close()
        m = self._start(film='none')
        m.shows('mac-record-none', 'no picture of the screen came')
        m.close()
        m = self._start(film='broken')
        m.shows('mac-record-broken', 'It ended early: The display was disconnected', '1 given')
        assert self._film()[3] > 1.5

    @keyword
    def a_big_recording_ends_in_time(self):
        most = 20_000_000
        m = self._start(film='noise', area='100 100 900 600', TOUR_FILM=str(most))
        m.shows('mac-record-full', 'It was stopped near its greatest size', '1 given')
        path, *_ = self._film()
        assert most / 2 < os.path.getsize(path) <= most, os.path.getsize(path)

    @keyword
    def hiding_the_app_changes_nothing(self):
        m = self._start()
        m.says('records ')
        m.p.send_signal(signal.SIGHUP)
        m.says('hides')
        time.sleep(3)
        assert len(self._windows(m)) == 2, self._windows(m)
        m.tell()
        m.says('presses Stop Recording')
        until('a whole film', lambda: 'stopped' in m.said() and not self._windows(m), 10)
        time.sleep(1)
        assert m.p.poll() is None and self._film()[3] > 2.5

    @keyword
    def the_end_of_the_app_loses_little(self):
        m = self._start()
        m.says('records ')
        time.sleep(5)
        m.p.send_signal(signal.SIGUSR2)
        m.p.wait(20)
        whole = self._film()[3]
        assert whole > 4, whole
        m = self._start()
        m.says('records ')
        time.sleep(9)
        m.p.kill()
        m.p.wait()
        left = self._film()[3]
        assert left > 3.5, left

    @keyword
    def apps_that_record_close(self):
        while self.open:
            self.open.pop().close()

    @keyword
    def no_recording_stays(self):
        self.apps_that_record_close()
        shutil.rmtree(self.made, ignore_errors=True)
