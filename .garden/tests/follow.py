"""Does what a page of the documentation says, literally: a newcomer who only copies and pastes.

usage: follow.py PAGE.md FOLDER

Each ```blood block becomes the file that the text just above it names, and each ```sh block is run,
in order, in one shell that starts in FOLDER. A line that only starts the program, such as
`target/counter`, keeps a copy of it instead, `counter-1` for the first such line and so on, for the
test to open. Nothing else is added, so a step the page forgets fails here as it would for a reader.
"""
import pathlib, re, subprocess, sys

page, folder = pathlib.Path(sys.argv[1]).read_text(), pathlib.Path(sys.argv[2]).resolve()
script, above, started = ['set -ex'], 0, 0
for block in re.finditer(r'^```(\w*)\n(.*?)^```$', page, re.S | re.M):
    kind, body = block.groups()
    said = page[above:block.start()]
    above = block.end()
    if kind == 'blood':
        names = re.findall(r'`([\w./-]+\.blood)`', said)
        if not names:
            sys.exit('follow: the page does not say which file this goes in:\n' + body)
        script.append("cat > '%s' <<'END_OF_FILE'\n%sEND_OF_FILE" % (names[-1], body))
    elif kind == 'sh':
        for line in body.splitlines():
            if re.fullmatch(r'target/[\w-]+', line.strip()):
                started += 1
                line = "cp '%s' '%s/%s-%d'" % (line.strip(), folder, pathlib.Path(line.strip()).name, started)
            script.append(line)
if not started:
    sys.exit('follow: the page never starts the app')
folder.mkdir(parents=True, exist_ok=True)
sys.exit(subprocess.run(['sh', '-c', '\n'.join(script)], cwd=folder).returncode)
