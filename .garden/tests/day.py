"""A whole day of Sparebook: 24 hours by the clock, in its sandbox, behind all other windows.

    python3 day.py start            begins one, of the app at this commit, and comes back at once
    python3 day.py check            says how it went, and fails unless a whole day is over and nothing went wrong

The app is used as somebody would who leaves it open: three times an hour it goes round its pages, ticks and copies the
shopping list, edits a thing, changes one and takes that back, which it keeps on the disk. In between it looks each minute
what day it is. That is some 2,000 presses, as in steady.robot, here at the pace of a day. `start` copies the app, so that builds and other tests leave it alone. A recorder beside it notes every
five minutes whether the app is there, and at once when it ends and why: a window closed by hand is no fault. It also notes its memory and the processor time it took, in target/day/record.jsonl. Times are from
a clock that also counts while the Mac sleeps, and from one that doesn't: only time awake counts as running."""
import datetime, glob, hashlib, json, os, shutil, subprocess, sys, time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
DAY = os.path.join(ROOT, 'target', 'day')
RECORD, APP = os.path.join(DAY, 'record.jsonl'), os.path.join(DAY, 'Sparebook Day.app')
PROGRAM = os.path.join(APP, 'Contents', 'MacOS', 'Sparebook Day')
HOURS = 24
EVERY = 300
# What the app is made of: if none of it changed since, the day is still this app's.
MADE_OF = ['core', 'mac', 'examples/sparebook/core', 'examples/sparebook/mac', 'package.lock']
# What may be left of a day in MB, as steady.robot allows the tour.
MOST_MB = 10
# A day of processor time has 86,400 seconds: one in a hundred is hardly any.
MOST_CPU = 864
CLOSED = 'its window was closed by a click'
# As the messages in examples/sparebook/core. What it changes it changes back, so each round finds the book as the first did.
ROUND = '1:0 2:1 12:1 14 1:1 40:2 40:2 41 60 1:2 50:3 50:2 1:0 5:1 5:0 6:2 6:2 4 11:3 14 2:5 24:5 24:5 2:4 20:4 60 23:4 3'


def git(*args):
    return subprocess.run(['git', *args], cwd=ROOT, capture_output=True, text=True, check=True).stdout.strip()


def made_of(commit):
    return hashlib.sha256('\n'.join(git('rev-parse', '%s:%s' % (commit, p)) for p in MADE_OF).encode()).hexdigest()


def note(**what):
    with open(RECORD, 'a') as f:
        f.write(json.dumps({'at': time.strftime('%Y-%m-%dT%H:%M:%S%z'), 'clock': time.time(), 'awake': time.clock_gettime(time.CLOCK_UPTIME_RAW), **what}) + '\n')


def crashes(since):
    return [f for f in glob.glob(os.path.expanduser('~/Library/Logs/DiagnosticReports/Sparebook Day*')) if os.path.getmtime(f) >= since]


def system_log(pid, since, until):
    """What the Mac's own log has of this process, one line each. Later its number may be another's, so it has an end."""
    at = lambda t: time.strftime('%Y-%m-%d %H:%M:%S', time.localtime(t))
    try:
        return subprocess.run(['/usr/bin/log', 'show', '--style', 'compact', '--start', at(since), '--end', at(until), '--predicate', 'processID == %d' % pid],
                              capture_output=True, text=True, errors='replace', timeout=120).stdout.splitlines()
    except (OSError, subprocess.TimeoutExpired):
        return []


def how_it_ended(code, crashed, log):
    """Why the app is gone, in words for the record. Only a click right before a normal exit says that somebody closed it."""
    if crashed:
        return 'it crashed'
    if code < 0:
        return 'signal %d stopped it' % -code
    if code > 0:
        return 'it gave up with code %d' % code
    when = lambda l: datetime.datetime.strptime(l[:23], '%Y-%m-%d %H:%M:%S.%f')
    clicks = [when(l) for l in log if 'trackMouse send action on mouseUp' in l]
    exits = [when(l) for l in log if 'Entering exit handler' in l]
    if clicks and exits and 0 <= (exits[-1] - clicks[-1]).total_seconds() < 1:
        return CLOSED
    return 'it ended normally, and the log shows no click that closed its window'


def start():
    if os.path.exists(RECORD) and alive(read()[0].get('pid', 0)):
        sys.exit('a day is running already, since %s' % read()[0]['at'])
    dirty = git('status', '--porcelain', '--', *MADE_OF)
    if dirty:
        sys.exit('commit first, or nobody can say what ran:\n' + dirty)
    if os.path.exists(DAY):
        os.rename(DAY, DAY + time.strftime('-until-%Y%m%d-%H%M%S'))
    os.makedirs(DAY)
    run = lambda *a, **more: subprocess.run(a, cwd=ROOT, check=True, capture_output=True, text=True, **more)
    run('blood', 'build', 'sparebook.mac.main', '-o', 'target/day/program')
    # A name and a container of its own: nobody's book is touched, and no test that ends Sparebook ends this one.
    run('sh', 'mac/bundle.sh', 'target/day/program', 'Sparebook Day', 'com.joebad.sparebook.day', '1.0', '1', '-', 'target/day', 'examples/sparebook/icon.png', env={**os.environ, 'PLASMA_OFFLINE': '1'})
    subprocess.Popen([sys.executable, os.path.abspath(__file__), 'record'], cwd=ROOT, start_new_session=True, stdin=subprocess.DEVNULL, stdout=open(os.path.join(DAY, 'recorder.txt'), 'w'), stderr=subprocess.STDOUT)
    for _ in range(60):
        time.sleep(1)
        if os.path.exists(RECORD):
            print('a day of Sparebook has begun: %s' % json.dumps(read()[0]))
            return
    sys.exit('it never began: ' + open(os.path.join(DAY, 'recorder.txt')).read())


def alive(pid):
    try:
        os.kill(pid, 0)
        return pid > 0
    except OSError:
        return False


def seconds(text):
    """Processor time as ps says it, such as 1:02.50 or 1-02:03:04."""
    days, _, rest = text.rpartition('-')
    total = 0.0
    for part in rest.split(':'):
        total = total * 60 + float(part)
    return total + int(days or 0) * 86400


def record():
    minutes = HOURS * 60 + 10
    script = '10* %s; 1:0 pause:5000; ' % ROUND + '; '.join(['%s; 20* 61 pause:60000' % ROUND] * (minutes // 20 + 2))
    said = open(os.path.join(DAY, 'said.txt'), 'w')
    app = subprocess.Popen([PROGRAM, '--sample'], stdin=subprocess.DEVNULL, stdout=said, stderr=said, env={**os.environ, 'PLASMA_BEHIND': '1', 'PLASMA_CLIPBOARD': 'sparebook-day', 'PLASMA_PLAY': script})
    commit = git('rev-parse', 'HEAD')
    note(event='began', pid=app.pid, commit=commit, made_of=made_of(commit), recorder=os.getpid())
    began = time.clock_gettime(time.CLOCK_UPTIME_RAW)
    first = time.time()
    while time.clock_gettime(time.CLOCK_UPTIME_RAW) - began < minutes * 60:
        # The first looks come sooner, to have its memory from early on.
        try:
            app.wait(60 if time.time() - first < 600 else EVERY)
        except subprocess.TimeoutExpired:
            pass
        else:
            over = time.time()
            # A crash report and the log's last lines take a moment to be there.
            time.sleep(5)
            found = crashes(first)
            note(event='ended', code=app.returncode, crashes=found, why=how_it_ended(app.returncode, found, system_log(app.pid, over - 10, over + 2)))
            return
        ps = subprocess.run(['ps', '-o', 'rss=,time=', '-p', str(app.pid)], capture_output=True, text=True).stdout.split()
        foot = subprocess.run(['footprint', '-p', str(app.pid), '-f', 'bytes'], capture_output=True, text=True).stdout
        size = [int(l.split('Footprint:')[1].split()[0]) for l in foot.splitlines() if 'Footprint:' in l]
        note(event='looked', rss_kb=int(ps[0]), cpu_s=seconds(ps[1]), footprint=size[0] if size else None)
    note(event='a day is over', crashes=crashes(first))
    app.terminate()


def read():
    with open(RECORD) as f:
        return [json.loads(l) for l in f if l.strip()]


def check():
    if not os.path.exists(RECORD):
        sys.exit('day: no day was begun. Begin one: python3 .garden/tests/day.py start')
    all_ = read()
    first, last, looks = all_[0], all_[-1], [n for n in all_ if n['event'] == 'looked']
    awake, clock = (last['awake'] - first['awake']) / 3600, (last['clock'] - first['clock']) / 3600
    print('day: began %s at commit %s' % (first['at'], first['commit']))
    print('day: %.2f hours awake, %.2f by the clock, %d looks, last %s: %s' % (awake, clock, len(looks), last['at'], last['event']))
    scenes = [l for l in open(os.path.join(DAY, 'said.txt'), errors='replace') if l.startswith('play: scene')]
    held = [int(l.split(' messages, ')[1].split(' kB')[0]) / 1024 for l in scenes]
    for l in scenes:
        print('day: ' + l.strip())
    if looks:
        print('day: %.1f s of processor time; %.0f MB in memory at first, %.0f at last, %.0f at most' % (looks[-1]['cpu_s'], looks[0]['rss_kb'] / 1024, looks[-1]['rss_kb'] / 1024, max(n['rss_kb'] for n in looks) / 1024))
    wrong = []
    if any(n['event'] == 'ended' for n in all_):
        if last.get('why') == CLOSED:
            wrong.append('%s at %s, which is no fault of the app: begin another day and leave the window open' % (CLOSED, last['at']))
        else:
            wrong.append('the app ended by itself: %s' % last)
    found = crashes(first['clock'])
    if found:
        wrong.append('crash reports: %s' % found)
    if last['event'] == 'looked' and time.time() - last['clock'] > 3 * EVERY:
        wrong.append('nobody has looked since %s: the recorder ended, and nothing is known after that' % last['at'])
    gaps = [b['awake'] - a['awake'] for a, b in zip(all_, all_[1:])]
    if gaps and max(gaps) > 3 * EVERY:
        wrong.append('for %d minutes nobody looked' % (max(gaps) / 60))
    if made_of('HEAD') != first['made_of']:
        wrong.append('the app or Plasma has changed since: %s' % git('diff', '--stat', first['commit'], 'HEAD', '--', *MADE_OF))
    if awake < HOURS:
        wrong.append('only %.2f of %d hours are over' % (awake, HOURS))
    # The first scene warms it up, as in steady.robot. After that every second one ends idle, on the same page.
    idle = held[1::2]
    if len(idle) > 1:
        print('day: %.1f MB in use when it was idle at first, %.1f at last' % (idle[0], idle[-1]))
    # Three rounds an hour. Without them it only stood there, or hung.
    if len(idle) < HOURS * 3 - 2:
        wrong.append('it was used %d times, where a day has %d' % (len(idle), HOURS * 3))
    if len(idle) > 1 and idle[-1] - idle[0] > MOST_MB:
        wrong.append('the day left %.1f MB' % (idle[-1] - idle[0]))
    if looks and looks[-1]['cpu_s'] > MOST_CPU:
        wrong.append('it took %.0f s of processor time' % looks[-1]['cpu_s'])
    if wrong:
        sys.exit('day: not proven: ' + '; '.join(wrong))
    print('day: ok')


{'start': start, 'record': record, 'check': check}[sys.argv[1]]()
