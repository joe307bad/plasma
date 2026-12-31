"""An iPhone page that is drawn again while it still opens, in the tour. A debugger reads what UIKit is told, as a
wrong number there only sometimes shows on the screen.

usage, with Xcode's own Python: xcrun python3 opening.py APP IDENTIFIER PICTURES
"""
import os, re, signal, subprocess, sys, threading, time

from lines import App, expect

AGAIN = '101'  # examples/tour/phone/main.blood
TIMES = 5
TOP = ('id window = (id)[(id)[(id)[(Class)objc_getClass("UIApplication") sharedApplication] windows] firstObject]; '
       'id page = (id)[(id)[(id)[window rootViewController] selectedViewController] topViewController]; '
       'id body = (id)objc_getAssociatedObject(page, (SEL)sel_registerName("plasmaBody")); ')
# Everything on the page, and what of it is wider than the window or has no width.
SIZES = (TOP + 'id q = (id)[(Class)objc_getClass("NSMutableArray") arrayWithObject:body]; int all = 0, wrong = 0; '
         'while ((unsigned long)[q count]) { id v = (id)[q objectAtIndex:0]; (void)[q removeObjectAtIndex:0]; '
         'if ((bool)[v isKindOfClass:(Class)objc_getClass("UILabel")]) { Four b = (Four)[v bounds]; all++; if (!(b.width > 1 && b.width < 1000)) wrong++; } '
         '(void)[q addObjectsFromArray:(id)[v subviews]]; } ')
# A line that waits for a card that isn't on the page, and a finger that scrolls.
LOST = (TOP + 'id waits = (id)objc_getAssociatedObject(page, (SEL)sel_registerName("plasmaLater")); '
        'id card = (id)[[(Class)objc_getClass("UIView") alloc] init]; (void)[waits addObject:(id)[(Class)objc_getClass("NSArray") arrayWithObject:card]]; '
        '(void)[(id)[body delegate] performSelector:(SEL)sel_registerName("scrollViewDidScroll:") withObject:body]; (void)[waits removeLastObject]; ')


def opening(app, bundle, shots):
    def sim(*a, **k):
        return subprocess.run(['xcrun', 'simctl', *a], check=True, capture_output=True, text=True, **{'timeout': 120, **k}).stdout.strip()

    def told(pid):
        """The room above, left of, below and right of every screen, each time UIKit is given it while the page opens."""
        d = subprocess.Popen(['xcrun', 'lldb', '--batch', '-p', pid,
                              '-o', 'breakpoint set -n "-[UIViewController setAdditionalSafeAreaInsets:]" -G true -C "register read d0 d1 d2 d3"',
                              '-o', 'continue'], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, start_new_session=True)
        # Until it was drawn again and nothing came for a while. How long that takes depends on what else this
        # computer does.
        lines, seen, begun, last = [], 0, time.time(), time.time()
        reader = threading.Thread(target=lambda: lines.extend(iter(d.stdout.readline, '')), daemon=True)
        reader.start()
        while time.time() - begun < 90 and d.poll() is None:
            time.sleep(0.5)
            now = sum(bool(re.match(r'\s*d[0-3] = ', l)) for l in list(lines))
            if now != seen:
                seen, last = now, time.time()
            if seen >= 16 and time.time() - last > 6:
                break
        # The debugger and what it started; the app goes with them, and can be started afresh.
        try:
            os.killpg(d.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
        d.wait()
        reader.join(10)
        said = ''.join(lines)
        subprocess.run(['xcrun', 'simctl', 'terminate', udid, bundle], capture_output=True)
        numbers = re.findall(r'^\s*d[0-3] = (\S+)', said, re.M)
        if not numbers or len(numbers) % 4:
            raise AssertionError('the debugger saw nothing given: ' + said[-1500:])
        return [tuple(numbers[i:i + 4]) for i in range(0, len(numbers), 4)]

    runtime = [l.split()[-1] for l in sim('list', 'runtimes', 'ios').splitlines() if re.match(r'iOS (2[6-9]|[3-9]\d)', l) and 'unavailable' not in l][-1]
    given = os.environ.get('PLASMA_PHONE', '')  # one that is there already, by its id
    udid = given or sim('create', 'PlasmaOpening', 'iPhone 17 Pro', runtime)
    try:
        if not given:
            sim('boot', udid)
        sim('bootstatus', udid, '-b', timeout=300)
        sim('install', udid, app)
        press = ('-PlasmaOpen', 'form', '-PlasmaPress', AGAIN)
        rooms = told(sim('launch', '--wait-for-debugger', '--terminate-running-process', udid, bundle, *press).split()[-1])
        print('the room UIKit was given, %d times: %s' % (len(rooms), sorted(set(rooms))))
        if len(rooms) < 4:
            raise AssertionError('it wasn\'t drawn again')
        if set(rooms) != {('0',) * 4}:
            raise AssertionError('UIKit was given room that no screen of the tour asks for')
        for i in range(TIMES):
            if i:
                it.p.Kill()  # while the debugger has it, nothing else can end it
            pid = sim('launch', '--terminate-running-process', udid, bundle, *press).split()[-1]
            time.sleep(2)
            it = App(pid)
            texts, wrong = divmod(int(it.tell(SIZES, ('', '(id)[(id)[(Class)objc_getClass("NSNumber") numberWithInt:all * 1000 + wrong] description]')).strip()), 1000)
            if texts < 3 or wrong:
                raise AssertionError('drawn again while it opened, %d of the page\'s %d texts have no proper width' % (wrong, texts))
        print('drawn again while it opened, whole %d times' % TIMES)
        os.makedirs(shots, exist_ok=True)
        sim('io', udid, 'screenshot', os.path.join(shots, 'tour-iphone-again.png'))
        try:
            said = it.tell(LOST)
        except AssertionError as e:
            raise AssertionError('scrolled with a line that has nowhere to go, the app never came back: %s' % e)
        expect('scrolled with a line that has nowhere to go', said, 'done')
    finally:
        if not given:
            subprocess.run(['xcrun', 'simctl', 'delete', udid], capture_output=True)


if __name__ == '__main__':
    opening(*sys.argv[1:])
    print('opening: ok')
