"""What can be done with a table's line, in the tour: from a menu on a Mac, and by dragging the line to the
left on an iPhone. No pointer is moved and no key pressed, as somebody may be working here: the debugger
tells the app's own controls what AppKit or UIKit would, and reads what they then are.

usage, with Xcode's own Python: xcrun python3 lines.py mac TOUR | lines.py phone APP IDENTIFIER PICTURES
"""
import os, re, subprocess, sys, time

FIND = ('id q = (id)[(Class)objc_getClass("NSMutableArray") arrayWithObject:%s]; id found = (id)[(Class)objc_getClass("NSMutableArray") array]; '
        'while ((unsigned long)[q count]) { id v = (id)[q objectAtIndex:0]; (void)[q removeObjectAtIndex:0]; if (%s) (void)[found addObject:v]; (void)[q addObjectsFromArray:(id)[v subviews]]; } ')


def words(*parts):
    """An answer of several parts in one line. Not a format: the debugger can't call what takes any number of values."""
    return ('id w = (id)[(Class)objc_getClass("NSMutableArray") array]; ' + ''.join('(void)[w addObject:(id)%s]; ' % p for p in parts), '(id)[w componentsJoinedByString:@" "]')


def number(of, kind='Long'):
    return '[(Class)objc_getClass("NSNumber") numberWith%s:%s]' % (kind, of)


class App:
    """An app that the debugger stays with: finding it takes long, asking it doesn't."""

    def __init__(self, pid):
        sys.path.insert(0, subprocess.run(['xcrun', 'lldb', '-P'], check=True, capture_output=True, text=True).stdout.strip())
        import lldb
        self.lldb, self.all = lldb, lldb.SBDebugger.Create()
        self.all.SetAsync(True)
        wrong = lldb.SBError()
        self.p = self.all.CreateTarget('').AttachToProcessWithID(self.all.GetListener(), int(pid), wrong)
        if wrong.Fail():
            raise AssertionError('the debugger can\'t reach the app: %s' % wrong)
        self._until(lldb.eStateStopped)
        self.go()

    def _until(self, state):
        """The state changes as its events are read."""
        event, until = self.lldb.SBEvent(), time.time() + 30
        while self.p.GetState() != state:
            if time.time() > until:
                raise AssertionError('the app is %s' % self.lldb.SBDebugger.StateAsCString(self.p.GetState()))
            self.all.GetListener().WaitForEvent(1, event)

    def go(self):
        self.p.Continue()
        self._until(self.lldb.eStateRunning)

    def tell(self, code, answer=('', '(id)@"done"')):
        """Runs code in the app while it stands still, gives what it answers, and lets the app go on for a second."""
        # Only while the app waits for something to do: in the middle of drawing, half of its controls are gone.
        for _ in range(60):
            self.p.Stop()
            self._until(self.lldb.eStateStopped)
            if 'mach_msg' in (self.p.GetThreadAtIndex(0).GetFrameAtIndex(0).GetFunctionName() or ''):
                break
            self.go()
            time.sleep(0.25)
        else:
            raise AssertionError('the app never came to rest')
        how = self.lldb.SBExpressionOptions()
        how.SetLanguage(self.lldb.eLanguageTypeObjC_plus_plus)
        how.SetPrefix('struct Two { double x, y; }; struct Four { double x, y, width, height; };')
        how.SetTimeoutInMicroSeconds(20000000)
        # A signal left from stopping the app would interrupt what is asked; this short wait takes it instead.
        for _ in range(5):
            if not self.p.GetThreadAtIndex(0).GetFrameAtIndex(0).EvaluateExpression('(int)usleep(100000)', how).GetError().Fail():
                break
        v = self.p.GetThreadAtIndex(0).GetFrameAtIndex(0).EvaluateExpression(code + answer[0] + answer[1], how)
        said, wrong = v.GetObjectDescription(), v.GetError()
        self.go()
        time.sleep(1)
        if wrong.Fail() or not said:
            raise AssertionError('no answer: ' + ' '.join(l[:300] for l in str(wrong).splitlines() if 'error' in l))
        return said


def expect(what, got, wanted):
    print('%s: %s' % (what, ' '.join(got.split())))
    if wanted not in ' '.join(got.split()):
        raise AssertionError('%s: expected "%s", got: %s' % (what, wanted, got))


# --- a Mac

# The app's window is the one with a toolbar: a tooltip can come before it in the list.
WINDOW = ('(id)[(id)[(id)[(id)[(Class)objc_getClass("NSApplication") sharedApplication] windows] filteredArrayUsingPredicate:'
          '(id)[(Class)objc_getClass("NSPredicate") predicateWithFormat:@"toolbar != nil" argumentArray:(id)0]] objectAtIndex:0]')
NAMES = FIND % ('(id)[%s contentView]' % WINDOW,
                '(id)[v menu] && (bool)[v isKindOfClass:(Class)objc_getClass("NSButton")] && (unsigned long)[(id)[v title] length]')
# AppKit wakes the app after somebody chose from a menu; the debugger has to do that itself.
WAKE = ('(void)[(id)[(Class)objc_getClass("NSApplication") sharedApplication] postEvent:(id)[(Class)objc_getClass("NSEvent") otherEventWithType:(unsigned long)15 '
        'location:(struct Two){0,0} modifierFlags:(unsigned long)0 timestamp:(double)0 windowNumber:(long)0 context:(id)0 subtype:(short)0 data1:(long)0 data2:(long)0] atStart:(bool)0]; ')


def mac(tour):
    app = subprocess.Popen([tour, '--show', 'table'], env=dict(os.environ, PLASMA_BEHIND='1'), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    try:
        time.sleep(3)
        it = App(app.pid)
        read = NAMES + ('id b = (id)[found objectAtIndex:1]; id i = (id)[(id)[b menu] itemAtIndex:0]; ')
        answer = words(number('(long)[found count]'), '@"lines,"', '[b title]', '@"has"', number('(long)[(id)[b menu] numberOfItems]'), '[i title]', '@"state"', number('(long)[i state]'),
                       '@"enabled"', number('(long)(bool)[i isEnabled]'), '@"spoken"', '[(id)[(id)[b accessibilityCustomActions] objectAtIndex:0] name]')
        expect('the menu of the second line', it.tell(read, answer), '3 lines, Draw it on a Mac has 1 Done state 0 enabled 1 spoken Done')
        # What a right click finds, wherever in the line it lands: a menu, on every control there.
        bare = FIND % ('(id)[(id)[(id)[found0 objectAtIndex:1] superview] superview]', '(bool)[v isKindOfClass:(Class)objc_getClass("NSButton")] && !(id)[v menu]')
        expect('controls in that line without the menu', it.tell(NAMES.replace('found', 'found0').replace('id q ', 'id q0 ').replace('[q ', '[q0 ') + bare, words(number('(long)[found count]'), '@"left"')), '0 left')
        it.tell(read + '(void)[(id)[b menu] performActionForItemAtIndex:(long)0]; ' + WAKE)
        expect('after choosing it', it.tell(read, answer), 'Done state 1 enabled 1 spoken Done, on')
        it.tell(read + 'id a = (id)[(id)[b accessibilityCustomActions] objectAtIndex:0]; (void)[(id)[a target] performSelector:(SEL)[a selector]]; ' + WAKE)
        expect('after VoiceOver\'s action', it.tell(read, answer), 'Done state 0 enabled 1 spoken Done')
    finally:
        os.kill(app.pid, 9)  # Popen.kill takes an app with the debugger in it for ended


# --- an iPhone

SLIDES = FIND % ('(id)[(id)[(id)[(Class)objc_getClass("UIApplication") sharedApplication] windows] firstObject]', '(bool)[v isKindOfClass:(Class)objc_getClass("PlasmaSlide")]')
LINE = SLIDES + ('id s = (id)[found objectAtIndex:1]; id parts = (id)[(id)[(id)[s subviews] objectAtIndex:0] arrangedSubviews]; id all = (id)[parts objectAtIndex:0]; '
                 # A dot that is pressed by itself is a button beside the line's own, and the two are in one view.
                 'id theLine = (bool)[all isKindOfClass:(Class)objc_getClass("UIButton")] ? all : (id)[(id)[all subviews] objectAtIndex:0]; id theAct = (id)[parts objectAtIndex:1]; ')
STANDS = words(number('(long)[found count]'), '@"lines, aside"', number('(long)((struct Two)[s contentOffset]).x'), '@"of"',
               number('(long)(((struct Two)[s contentSize]).x - ((struct Four)[s bounds]).width)'), '@","', '[theAct accessibilityLabel]')


# What a finger finds in the second line: at its start, and on the dot that is pressed by itself.
DOT = LINE + ('id theDot = (id)[(id)[all subviews] objectAtIndex:1]; struct Four d = (struct Four)[theDot bounds]; id w = (id)[all window]; '
              'id onDot = (id)[w hitTest:(struct Two)[theDot convertPoint:(struct Two){d.width / 2, d.height / 2} toView:(id)w] withEvent:(id)nil]; '
              'id onLine = (id)[w hitTest:(struct Two)[theLine convertPoint:(struct Two){20, 20} toView:(id)w] withEvent:(id)nil]; ')
FOUND = words('(onDot == theDot ? @"dot" : @"something else")', '(onLine == theLine ? @"line" : @"something else")', number('(long)d.width'), '@"by"', number('(long)d.height'), '[theDot accessibilityLabel]')
FOUND = (FOUND[0].replace('id w =', 'id said =').replace('[w addObject', '[said addObject'), FOUND[1].replace('[w ', '[said '))


def drag(it, to):
    """What UIKit tells the app when a finger lets a line go at `to` points, or that share of the way."""
    it.tell(LINE + '(void)[(id)[s delegate] scrollViewWillBeginDragging:s]; double theMost = ((struct Two)[s contentSize]).x - ((struct Four)[s bounds]).width; '
         '(void)[s setContentOffset:(struct Two){theMost * %s, 0}]; (void)[(id)[s delegate] scrollViewDidEndDragging:s willDecelerate:(bool)0]; ' % to)


def aside(it):
    said = it.tell(LINE, STANDS)
    at, most = map(float, re.search(r'aside (-?\d+) of (\d+)', said).groups())
    return 'open' if abs(at - most) <= 1 and most >= 44 else 'closed' if at == 0 else 'part way', said


def phone(app, bundle, shots):
    def sim(*a, **k):
        return subprocess.run(['xcrun', 'simctl', *a], check=True, capture_output=True, text=True, **k).stdout.strip()
    runtime = [l.split()[-1] for l in sim('list', 'runtimes', 'ios').splitlines() if re.match(r'iOS (2[6-9]|[3-9]\d)', l) and 'unavailable' not in l][-1]
    given = os.environ.get('PLASMA_PHONE', '')  # one that is there already, by its id
    udid = given or sim('create', 'PlasmaLines', 'iPhone 17 Pro', runtime)
    try:
        if not given:
            sim('boot', udid)
        sim('bootstatus', udid, '-b', timeout=300)
        sim('install', udid, app)
        pid = sim('launch', '--terminate-running-process', udid, bundle, '-PlasmaOpen', 'table').split()[-1]
        time.sleep(3)
        it = App(pid)
        os.makedirs(shots, exist_ok=True)
        found = it.tell(DOT, FOUND)
        expect('a finger on the dot, and at the line\'s start', found, 'dot line')
        wide, high = map(int, re.search(r'(\d+) by (\d+)', found).groups())
        if min(wide, high) < 44:
            raise AssertionError('the dot is too small for a finger: %s by %s' % (wide, high))
        expect('the dot says', found, 'Draw it on a Mac, Checked: not yet')
        it.tell(DOT + '(void)[theDot sendActionsForControlEvents:(unsigned long)64]; ')
        expect('after pressing the dot', it.tell(DOT, FOUND), 'Draw it on a Mac, Checked: done')
        it.tell(DOT + '(void)[theDot sendActionsForControlEvents:(unsigned long)64]; ')
        expect('and again', it.tell(DOT, FOUND), 'Draw it on a Mac, Checked: not yet')
        drag(it, '0.3')
        expect('let go early', ' '.join(aside(it)), 'closed 3 lines')
        drag(it, '0.8')
        expect('dragged to the left', ' '.join(aside(it)), 'open 3 lines')
        sim('io', udid, 'screenshot', os.path.join(shots, 'tour-iphone-slide.png'))
        it.tell(LINE + '(void)[theLine sendActionsForControlEvents:(unsigned long)64]; ')
        state = aside(it)
        expect('a tap elsewhere only closes it', ' '.join(state), 'closed 3 lines')
        expect('and nothing changed', state[1] + ' .', 'Done .')
        drag(it, '1')
        it.tell(LINE + '(void)[theAct sendActionsForControlEvents:(unsigned long)64]; ')
        expect('after pressing it', aside(it)[1], 'Done, on')
        drag(it, '1')
        sim('io', udid, 'screenshot', os.path.join(shots, 'tour-iphone-slide-on.png'))
        it.tell(LINE + 'id a = (id)[(id)[theLine accessibilityCustomActions] objectAtIndex:0]; (void)[(id)[a target] performSelector:(SEL)[a selector] withObject:a]; ')
        expect('after VoiceOver\'s action', aside(it)[1] + ' .', 'Done .')
    finally:
        if not given:
            subprocess.run(['xcrun', 'simctl', 'delete', udid], capture_output=True)


if __name__ == '__main__':
    {'mac': mac, 'phone': phone}[sys.argv[1]](*sys.argv[2:])
    print('lines: ok')
