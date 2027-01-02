*** Settings ***
Documentation     Plasma's use cases, proved on a Mac with the tour in examples/tour. Each test is tagged
...               case:plasma/SCENARIO/CASE for the use case in .garden/garden.toml it proves. Run it with
...               Garden's listener, from `start_run`, so Garden keeps the result, its screenshots and
...               its video against the commit it tested. Needs Blood 0.0.23 on PATH.
Library           Process
Library           OperatingSystem
# The tour's windows open behind all others and never take the keyboard: somebody may be working here.
Suite Setup       Set Environment Variable    PLASMA_BEHIND    1

*** Variables ***
${ROOT}           ${CURDIR}/../..
${TOUR}           ${ROOT}/target/tour-mac
${PHONE_APP}      ${ROOT}/target/phone/Plasma Tour.app
${PHONE_ID}       com.joebad.plasmatour
${SHOTS}          ${ROOT}/target/shots
${CHROME}         /Applications/Google Chrome.app/Contents/MacOS/Google Chrome

*** Test Cases ***
Breaking one of Apple's guidelines doesn't compile
    [Documentation]    Every program in refusals/ is refused for the rule it breaks, and the control compiles.
    [Tags]    case:plasma/production/refused
    ${r}=    Run Process    sh    refusals/check.sh    cwd=${ROOT}    stderr=STDOUT
    Log    ${r.stdout}
    Should Be Equal As Integers    ${r.rc}    0
    Should Contain    ${r.stdout}    ok       control compiles
    Should Not Contain    ${r.stdout}    WRONG
    Photograph What It Said    refusals    sh refusals/check.sh    ${r.stdout}

Every screen of the tour keeps Plasma's rules
    [Documentation]    The tour's tests audit every screen it can draw.
    [Tags]    case:plasma/production/mac    case:plasma/production/phone
    ${r}=    Run Process    blood    test    examples/tour/core    cwd=${ROOT}    stderr=STDOUT
    Log    ${r.stdout}
    Should Be Equal As Integers    ${r.rc}    0
    Should Contain    ${r.stdout}    failed=0

The tour opens as a Mac window
    [Documentation]    A window with Apple's sidebar and toolbar, from one description of a screen.
    [Tags]    case:plasma/production/mac
    Build The Tour
    Start Process    ${TOUR}    alias=tour
    Sleep    3s
    Process Should Be Running    tour
    [Teardown]    Terminate Process    tour

The tour opens at each place in its sidebar, and at Settings
    [Documentation]    Words, controls, a table, a page in sections, a form, an editor, and the Settings view.
    [Tags]    case:plasma/production/mac
    Build The Tour
    FOR    ${place}    IN    welcome    controls    table    sections    settings    list    pictures    drawing    waiting    form    writing    files
        Start Process    ${TOUR}    --show    ${place}    alias=${place}
        Sleep    2s
        Process Should Be Running    ${place}
        Terminate Process    ${place}
    END

The view that is showing, clicked again, leads back to its first page
    [Documentation]    The tour is opened at its Form, and Tour is clicked in the toolbar's switch, where it is chosen
    ...                already. Then Settings is clicked, which still changes the view. click.m makes real clicks in
    ...                the app's own queue, so the pointer isn't taken.
    [Tags]    case:plasma/production/mac
    Build The Tour
    Create Directory    ${SHOTS}
    ${r}=    Run Process    xcrun    --sdk    macosx    clang    -fobjc-arc    -dynamiclib    -framework    AppKit    .garden/tests/click.m    -o    target/click.dylib
    ...    cwd=${ROOT}    stderr=STDOUT
    Should Be Equal As Integers    ${r.rc}    0    ${r.stdout}
    A Click On A View Leads To    0    Welcome    tour-mac-view-again
    A Click On A View Leads To    1    Settings    tour-mac-view-other

A list item that wraps in markdown stays one item
    [Documentation]    Plasma's tests check what wrapped items, blank lines, headings and paragraphs become. Then
    ...                the tour's Welcome, whose third item is written over two lines, shows it as one.
    [Tags]    case:plasma/production/markdown
    ${r}=    Run Process    blood    test    core    cwd=${ROOT}    stderr=STDOUT
    Log    ${r.stdout}
    Should Be Equal As Integers    ${r.rc}    0
    Should Contain    ${r.stdout}    failed=0
    Build The Tour
    Start Process    ${TOUR}    --show    welcome    alias=markdown
    Sleep    3s
    Process Should Be Running    markdown
    [Teardown]    Terminate Process    markdown

The tour runs on an iPhone, and its layout keeps the guidelines at every text size
    [Documentation]    The same screens drawn by UIKit in an iOS 26 simulator. Each place is photographed
    ...                into target/shots, and every screen is audited at the smallest, usual and largest
    ...                text for clipped text, small controls and missing VoiceOver names. Needs Xcode 26 or later.
    [Tags]    case:plasma/production/phone    case:plasma/production/markdown
    ...    case:plasma/production/lists    case:plasma/production/images    case:plasma/production/custom    case:plasma/production/waiting
    ${sdk}=    Run Process    xcrun    --sdk    iphonesimulator    --show-sdk-version    stderr=STDOUT
    Skip If    ${sdk.rc} != 0 or int($sdk.stdout.strip().split('.')[0]) < 26    needs Xcode 26 or later, with its iOS SDK
    Build The iPhone Tour
    ${r}=    Run Process    sh    phone/photograph.sh    ${PHONE_APP}    ${PHONE_ID}    ${SHOTS}
    ...    tour-iphone-welcome\=    tour-iphone-markdown\=welcome    tour-iphone-controls\=controls    tour-iphone-table\=table    tour-iphone-sections\=sections    tour-iphone-settings\=settings
    ...    tour-iphone-list\=list    tour-iphone-search\=list?silver alpine    tour-iphone-pictures\=pictures    tour-iphone-drawing\=drawing    tour-iphone-waiting\=working    tour-iphone-writing\=writing    tour-iphone-files\=files
    ...    cwd=${ROOT}    stderr=STDOUT    timeout=900s
    Log    ${r.stdout}
    Should Be Equal As Integers    ${r.rc}    0    the iPhone layout breaks a guideline
    The Logs Should Be In    ${SHOTS}
    FOR    ${name}    IN    welcome    markdown    controls    table    sections    settings    list    search    pictures    drawing    waiting    writing    files
        File Should Exist    ${SHOTS}/tour-iphone-${name}.png
        Log    <img src="${SHOTS}/tour-iphone-${name}.png" width="300">    html=yes
    END

A table's line does more from a menu on a Mac
    [Documentation]    The menu for the right button is on every part of the line, has a check mark for what is on, and
    ...                VoiceOver has the same as an action. The debugger stands in for the pointer: see lines.py.
    [Tags]    case:plasma/production/line-actions
    Build The Tour
    ${r}=    Run Process    xcrun    python3    .garden/tests/lines.py    mac    ${TOUR}    cwd=${ROOT}    stderr=STDOUT    timeout=180s
    Log    ${r.stdout}
    Should Contain    ${r.stdout}    lines: ok

A table's line slides to the left on an iPhone
    [Documentation]    Dragged a little it closes again; further, it uncovers what can be done, and a tap elsewhere only
    ...                closes it. VoiceOver has the same as an action.
    ...                A dot with a message of its own is found and pressed by itself, and the rest of the line still is.
    [Tags]    case:plasma/production/line-actions
    ${r}=    Run Process    sh    phone/bundle.sh    tour.phone    tour_main    Plasma Tour    ${PHONE_ID}    1.0    1    sim    target/phone    examples/tour/icon.png
    ...    cwd=${ROOT}    stderr=STDOUT
    Should Be Equal As Integers    ${r.rc}    0    ${r.stdout}
    ${r}=    Run Process    xcrun    python3    .garden/tests/lines.py    phone    ${PHONE_APP}    ${PHONE_ID}    ${SHOTS}    cwd=${ROOT}    stderr=STDOUT    timeout=600s
    Log    ${r.stdout}
    Should Contain    ${r.stdout}    lines: ok
    FOR    ${name}    IN    slide    slide-on
        Log    <img src="${SHOTS}/tour-iphone-${name}.png" width="300">    html=yes
    END

A page on an iPhone is drawn whole when it is drawn again while it opens
    [Documentation]    Its data may change at that very moment. A debugger reads the room around the screens that UIKit is
    ...                given at each drawing, as a wrong number there broke a page only now and then. A line with nowhere
    ...                to go, left from an earlier drawing, doesn't hold the app up either.
    [Tags]    case:plasma/production/phone
    ${sdk}=    Run Process    xcrun    --sdk    iphonesimulator    --show-sdk-version    stderr=STDOUT
    Skip If    ${sdk.rc} != 0 or int($sdk.stdout.strip().split('.')[0]) < 26    needs Xcode 26 or later, with its iOS SDK
    Build The iPhone Tour
    ${r}=    Run Process    xcrun    python3    .garden/tests/opening.py    ${PHONE_APP}    ${PHONE_ID}    ${SHOTS}    cwd=${ROOT}    stderr=STDOUT    timeout=600s
    Log    ${r.stdout}
    Should Contain    ${r.stdout}    opening: ok
    Log    <img src="${SHOTS}/tour-iphone-again.png" width="300">    html=yes

The system is given what it asks for, not where it is
    [Documentation]    Every UIKit and AppKit function that is given a rectangle, a size or the like is given its numbers.
    ...                Without `move` it gets a pointer, reads other numbers, and mostly seems to work.
    [Tags]    case:plasma/production/phone    case:plasma/production/mac
    ${r}=    Run Process    python3    .garden/tests/bindings.py    phone    mac    cwd=${ROOT}    stderr=STDOUT
    Log    ${r.stdout}
    Should Contain    ${r.stdout}    bindings: ok

The iPhone's layout is checked whichever folder the results go to
    [Documentation]    A simulator can't write to /private/tmp or $TMPDIR, where agents keep their files. The audit
    ...                finishes there all the same, and its logs are there afterwards. The test above does it in the project.
    [Tags]    case:plasma/production/phone
    ${sdk}=    Run Process    xcrun    --sdk    iphonesimulator    --show-sdk-version    stderr=STDOUT
    Skip If    ${sdk.rc} != 0 or int($sdk.stdout.strip().split('.')[0]) < 26    needs Xcode 26 or later, with its iOS SDK
    Build The iPhone Tour
    ${temp}=    Evaluate    tempfile.mkdtemp()    modules=tempfile
    ${shared}=    Evaluate    tempfile.mkdtemp(dir='/private/tmp')    modules=tempfile
    FOR    ${folder}    IN    ${temp}    ${shared}
        Start Process    sh    phone/photograph.sh    ${PHONE_APP}    ${PHONE_ID}    ${folder}    tour-iphone\=
        ...    cwd=${ROOT}    stdout=${folder}/said.txt    stderr=STDOUT    alias=${folder}
    END
    FOR    ${folder}    IN    ${temp}    ${shared}
        ${r}=    Wait For Process    ${folder}    timeout=900s    on_timeout=terminate
        Log    ${r.stdout}
        Should Be Equal As Integers    ${r.rc}    0    ${folder}: ${r.stdout}[-1500:]    values=False
        The Logs Should Be In    ${folder}
    END
    Create Directory    ${SHOTS}
    Copy File    ${shared}/tour-iphone.png    ${SHOTS}/tour-iphone-from-private-tmp.png
    Log    <img src="${SHOTS}/tour-iphone-from-private-tmp.png" width="300">    html=yes
    [Teardown]    Run Keywords    Terminate All Processes    AND    Remove Directory    ${temp}    recursive=yes    AND    Remove Directory    ${shared}    recursive=yes

An iPhone check that fails says whether it was the log, the app or the layout
    [Documentation]    With steps/xcrun in place of a simulator, which does what goes wrong.
    [Tags]    case:plasma/production/phone
    ${out}=    With A Simulator That    is well    0
    ${out}=    With A Simulator That    writes no log    1
    Should Contain    ${out}    the simulator didn't write its log
    Should Contain    ${out}    tmp/photograph/audit-extra-small.log
    Should Not Contain    ${out}    guideline
    Should Not Contain    ${out}    stuck
    ${out}=    With A Simulator That    gets stuck    1
    Should Contain    ${out}    extra-small: the audit got stuck after: audit: at screen 2
    File Should Exist    ${ROOT}/target/stand-in/ended
    Should Not Contain    ${out}    guideline
    File Should Exist    ${ROOT}/target/stand-in/out/audit-extra-small.log
    ${out}=    With A Simulator That    finds a problem    1
    Should Contain    ${out}    large: table: a button is too small
    Should Contain    ${out}    the layout breaks a guideline
    ${out}=    With A Simulator That    starts nothing    1
    Should Contain    ${out}    the app doesn't start
    Should Not Contain    ${out}    didn't write its log

*** Keywords ***
A Click On A View Leads To
    [Arguments]    ${view}    ${title}    ${name}
    ${said}=    Set Variable    ${SHOTS}/${name}.err
    Remove File    ${said}
    ${app}=    Start Process    ${TOUR}    --show    form    stderr=${said}    env:DYLD_INSERT_LIBRARIES=${ROOT}/target/click.dylib    env:CLICK_VIEW=${view}
    Wait Until Keyword Succeeds    30s    0.2s    It Said In Turn    ${said}    title: Form
    Send Signal To Process    SIGUSR1    ${app}
    Wait Until Keyword Succeeds    30s    0.2s    It Said In Turn    ${said}    title: Form    click: view ${view} of 2    title: ${title}
    ${r}=    Run Process    python3    ${CURDIR}/photograph.py    ${app.pid}    ${SHOTS}/${name}.png    stderr=STDOUT
    Should Be Equal As Integers    ${r.rc}    0    ${r.stdout}
    Log    <img src="${SHOTS}/${name}.png" width="700">    html=yes
    [Teardown]    Terminate Process    ${app}

It Said In Turn
    [Arguments]    ${file}    @{lines}
    ${text}=    Get File    ${file}
    ${said}=    Evaluate    [l for l in $text.splitlines() if l.startswith(('title: ', 'click: '))]
    Should Be Equal    ${said}    ${lines}

Build The iPhone Tour
    ${r}=    Run Process    sh    phone/bundle.sh    tour.phone    tour_main    Plasma Tour    ${PHONE_ID}    1.0    1    sim    target/phone    examples/tour/icon.png
    ...    examples/tour/pictures/lake.jpg    examples/tour/pictures/moves.gif    examples/tour/icon.png
    ...    cwd=${ROOT}    stderr=STDOUT
    Log    ${r.stdout}
    Should Be Equal As Integers    ${r.rc}    0    the iPhone tour didn't build

The Logs Should Be In
    [Arguments]    ${folder}
    FOR    ${size}    IN    extra-small    large    accessibility-extra-extra-extra-large
        ${log}=    Get File    ${folder}/audit-${size}.log
        Should Contain    ${log}    audit: finished
    END

With A Simulator That
    [Documentation]    What photograph.sh says then. It must end with the exit code `rc`, and delete its simulator.
    [Arguments]    ${does}    ${rc}
    ${work}=    Normalize Path    ${ROOT}/target/stand-in
    Remove Directory    ${work}    recursive=yes
    Create Directory    ${work}
    ${r}=    Run Process    sh    phone/photograph.sh    Tour.app    com.example.tour    ${work}/out    cwd=${ROOT}    stderr=STDOUT    timeout=60s
    ...    env:PATH=${CURDIR}/steps:%{PATH}    env:STAND_IN=${work}    env:STAND_IN_DOES=${does}
    Log    ${r.stdout}
    Should Be Equal As Integers    ${r.rc}    ${rc}    ${does}: ${r.stdout}    values=False
    File Should Exist    ${work}/deleted
    RETURN    ${r.stdout}

Build The Tour
    ${r}=    Run Process    blood    build    tour.mac.main    -o    target/tour-mac    cwd=${ROOT}    stderr=STDOUT
    Should Be Equal As Integers    ${r.rc}    0    ${r.stdout}

Photograph What It Said
    [Documentation]    A picture of what a command printed, for a test that opens no window. Without Google Chrome there is none.
    [Arguments]    ${name}    ${command}    ${said}
    ${there}=    Run Keyword And Return Status    File Should Exist    ${CHROME}
    IF    not ${there}    RETURN
    ${text}=    Evaluate    html.escape('$ ' + $command + '\\n' + $said)    modules=html
    Create File    ${ROOT}/target/said/${name}.html    <meta charset="utf-8"><body style="margin:24px;background:#fff;color:#111"><pre style="font:15px/1.6 Menlo,monospace">${text}</pre>
    Create Directory    ${SHOTS}
    Remove File    ${SHOTS}/${name}.png
    ${r}=    Run Process    ${CHROME}    --headless    --disable-gpu    --hide-scrollbars    --window-size\=720,400    --user-data-dir\=${ROOT}/target/said/chrome
    ...    --screenshot\=${SHOTS}/${name}.png    file://${ROOT}/target/said/${name}.html    stderr=STDOUT    timeout=60s
    File Should Exist    ${SHOTS}/${name}.png    ${r.stdout}
    Log    <img src="${SHOTS}/${name}.png" width="720">    html=yes
