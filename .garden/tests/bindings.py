"""Checks that every function of the system's that is given one of Plasma's own C structs is given the struct
itself. Without `move`, Blood hands over where the struct is, which is what C means by a pointer; UIKit and AppKit
then read the struct's numbers from registers that hold something else. It compiles, and mostly seems to work.

usage: python3 bindings.py FOLDER...    each a package with its own structs
"""
import pathlib, re, sys

# What the system does want a pointer to, by its name there and the parameter's.
POINTERS = {('dataWithBytes:length:', 'bytes'), ('_Block_copy', 'b'),
            ('CMSampleBufferCreateCopyWithNewTiming', 'when')}


def look(folder):
    text = {f: f.read_text() for f in sorted(pathlib.Path(folder).glob('*.blood'))}
    structs = {n for t in text.values() for n in re.findall(r'@repr\(C\)[^\n]*?\bstruct (\w+)', t)}
    given, wrong = 0, []
    for f, t in text.items():
        for service in re.finditer(r'^[^\n/]*\bextern service \w+ \{(.*?)^\}', t, re.S | re.M):
            for d in re.finditer(r'(?:@(?:objc|c_symbol)\("([^"]+)"\)\s*)?\bfn (\w+)\((.*?)\)[^\n]*', service[1], re.S):
                there = d[1] or (re.search(r'= "(\w+)"', d[0]) or [0, d[2]])[1]
                for moved, name, kind in re.findall(r'(\bmove\s+)?\b(\w+): (?:std\.\w+\.)*(\w+)', d[3]):
                    if kind not in structs or (there, name) in POINTERS:
                        continue
                    given += 1
                    if not moved:
                        at = t[:service.start(1) + d.start()].count('\n') + 1
                        wrong.append('%s:%d: `%s: %s` of %s needs `move`' % (f, at, name, kind, there))
    return len(structs), given, wrong


if __name__ == '__main__':
    bad = []
    for folder in sys.argv[1:]:
        structs, given, wrong = look(folder)
        print('%s: %d C structs, given to the system %d times' % (folder, structs, given))
        # Finding none would mean that this no longer reads the bindings, not that they are right.
        if not structs or not given:
            wrong.append('%s: found no struct that the system is given' % folder)
        bad += wrong
    print('\n'.join(bad) or 'bindings: ok')
    sys.exit(bool(bad))
