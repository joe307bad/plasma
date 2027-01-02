"""A simulated iPhone, and a Mac app behind all other windows, for long.robot and files.robot. Nothing takes the screen, the
pointer or the keyboard: somebody may be working here."""
import os, re, signal, subprocess, sys, time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
TARGET, SHOTS = os.path.join(ROOT, 'target'), os.path.join(ROOT, 'target', 'shots')


def run(*args, **more):
    done = subprocess.run(args, capture_output=True, text=True, **{'cwd': ROOT, 'timeout': 600, **more})
    if done.returncode:
        raise AssertionError('%s: %s' % (' '.join(args)[:200], (done.stdout + done.stderr).strip()[-1500:]))
    return done.stdout.strip()


def until(what, found, seconds=60):
    end = time.time() + seconds
    while True:
        got = found()
        if got:
            return got
        if time.time() > end:
            raise AssertionError('never came: %s' % what)
        time.sleep(0.3)


def helper(source, phone):
    """A helper that is loaded into the app."""
    to = os.path.join(TARGET, source.replace('.m', '.dylib'))
    how = ['--sdk', 'iphonesimulator', 'clang', '-target', 'arm64-apple-ios26.0-simulator', '-framework', 'UIKit', '-framework', 'PhotosUI'] if phone else ['--sdk', 'macosx', 'clang', '-framework', 'AppKit', '-framework', 'ScreenCaptureKit', '-framework', 'CoreMedia', '-framework', 'CoreVideo'] if source == 'film.m' else ['--sdk', 'macosx', 'clang', '-framework', 'AppKit']
    run('xcrun', *how, '-framework', 'CoreGraphics', '-fobjc-arc', '-dynamiclib', os.path.join(HERE, source), '-o', to)
    return to


def words(picture):
    """What can be read in a picture, on one line."""
    tool = os.path.join(TARGET, 'words')
    if not os.path.exists(tool) or os.path.getmtime(tool) < os.path.getmtime(os.path.join(HERE, 'words.swift')):
        run('xcrun', '--sdk', 'macosx', 'swiftc', '-O', os.path.join(HERE, 'words.swift'), '-o', tool)
    # The reader takes a curly apostrophe for a straight one or the other way round.
    return ' '.join(run(tool, picture).replace('\u2019', "'").split())


class App:
    """What an app that was started says and shows."""

    def said(self):
        with open(self.log, errors='replace') as f:
            return f.read()

    def says(self, text, seconds=60):
        until('%r from the app, which said: %s' % (text, self.said()[-600:]), lambda: text in self.said(), seconds)

    def shows(self, name, *all, without=()):
        """Keeps a picture of the app once it shows all of these words."""
        path, seen = os.path.join(SHOTS, name + '.png'), ''
        os.makedirs(SHOTS, exist_ok=True)
        end = time.time() + 60
        while time.time() < end:
            self.picture(path)
            seen = words(path)
            if all_in(all, seen) and not any(w in seen for w in without):
                from robot.api import logger
                logger.info('<img src="%s" width="%d">' % (path, self.wide), html=True)
                return seen
            time.sleep(0.5)
        raise AssertionError('%s never shows %s without %s. At last: %s. The app said: %s' % (name, all, without, seen, self.said()[-600:]))


def all_in(wanted, seen):
    return all(w in seen for w in wanted)


class Phone(App):
    wide = 300

    def __init__(self):
        self.given = os.environ.get('PLASMA_PHONE', '')  # one that is there already, by its id
        self.id = self.given
        if not self.id:
            runtime = [l.split()[-1] for l in run('xcrun', 'simctl', 'list', 'runtimes', 'ios').splitlines() if re.match(r'iOS (2[6-9]|[3-9]\d)', l) and 'unavailable' not in l][-1]
            self.id = run('xcrun', 'simctl', 'create', 'PlasmaPages', 'iPhone 17 Pro', runtime)
            run('xcrun', 'simctl', 'boot', self.id)
        run('xcrun', 'simctl', 'bootstatus', self.id, '-b')

    def install(self, app, bundle):
        run('xcrun', 'simctl', 'install', self.id, app)
        # In the app's own storage: a simulator can't write or read everywhere.
        self.folder = os.path.join(run('xcrun', 'simctl', 'get_app_container', self.id, bundle, 'data'), 'tmp')
        os.makedirs(self.folder, exist_ok=True)
        self.folders = {**getattr(self, 'folders', {}), bundle: self.folder}

    def start(self, bundle, *options, helper=None, **env):
        self.log = os.path.join(self.folders[bundle], 'said.log')
        open(self.log, 'w').close()
        env = {'SIMCTL_CHILD_' + k: v for k, v in env.items()}
        if helper:
            env['SIMCTL_CHILD_DYLD_INSERT_LIBRARIES'] = helper
        run('xcrun', 'simctl', 'launch', '--terminate-running-process', '--stderr=' + self.log, self.id, bundle, *options, env={**os.environ, **env})

    def picture(self, path):
        run('xcrun', 'simctl', 'io', self.id, 'screenshot', path)

    def close(self):
        if not self.given:
            subprocess.run(['xcrun', 'simctl', 'delete', self.id], capture_output=True)


class Mac(App):
    wide = 700

    def __init__(self, program, *options, takes=False, **env):
        """With `takes`, it is told what to do on its standard input."""
        os.makedirs(SHOTS, exist_ok=True)
        self.log = os.path.join(TARGET, 'mac-said-%d.log' % os.getpid() if takes else 'mac-said.log')
        self.p = subprocess.Popen([program, *options], stdin=subprocess.PIPE if takes else None, stderr=open(self.log, 'w'), stdout=subprocess.DEVNULL, env={**os.environ, 'PLASMA_BEHIND': '1', **env})

    def picture(self, path):
        said = []

        def taken():
            r = subprocess.run([sys.executable, os.path.join(HERE, 'photograph.py'), str(self.p.pid), path], capture_output=True, text=True)
            said.append(r.stderr.strip()[-300:] or 'the app ended' if self.p.poll() is not None else r.stderr.strip()[-300:])
            return r.returncode == 0
        try:
            until('a window', taken, 30)
        except AssertionError as e:
            raise AssertionError('%s: %s' % (e, said[-1]))

    def tell(self):
        self.p.send_signal(signal.SIGUSR1)

    def close(self):
        self.p.kill()
        self.p.wait()
