*** Settings ***
Documentation     An app can show a lot: long lists, pictures, drawings of its own, and progress while slow
...               work runs. Proved on a Mac with the tour in examples/tour, and on an iPhone by the
...               last test in tour.robot. Each test is tagged case:plasma/SCENARIO/CASE for the use
...               case in .garden/garden.toml it proves.
Library           Process
Library           OperatingSystem
Library           String
# The tour's windows open behind all others and never take the keyboard: somebody may be working here.
Suite Setup       Prepare The Tour

*** Variables ***
${ROOT}           ${CURDIR}/../..
${TOUR}           ${ROOT}/target/tour-mac
${SHOTS}          ${ROOT}/target/shots
# A frame has 16 ms on a screen that draws 60 a second. After a tenth of a second an answer is no
# longer felt to be at once, and after a quarter an app seems not to answer.
${FRAME}          ${16}
${ANSWER}         ${100}
${WAIT}           ${250}

*** Test Cases ***
A list of 10,000 rows scrolls smoothly
    [Documentation]    The tour's list scrolls from its first line to its last, ten lines a frame, on a real
    ...                window. What each frame takes is measured, with the lines it builds and its drawing:
    ...                the work of the thread the screen is on, as this Mac may be busy with other things.
    [Tags]    case:plasma/production/lists
    ${said}=    Watch The Tour    list    pace: scrolled    PLASMA_SCROLL=1
    ${found}=    Get Regexp Matches    ${said}    pace: scrolled (\\d+) lines, (\\d+) frames, longest \\d+ ms, work (\\d+) ms    1    2    3
    Should Be Equal As Integers    ${found}[0][0]    10000
    Should Be True    ${found}[0][1] > 900    only ${found}[0][1] frames
    Should Be True    ${found}[0][2] <= ${FRAME}    a frame took ${found}[0][2] ms of work

A list of 10,000 rows can be searched
    [Documentation]    The search field is filled in as if somebody typed there. The lines that match are
    ...                found before the next letter could be typed, and the window shows them.
    [Tags]    case:plasma/production/lists
    ${said}=    Watch The Tour    list    pace: searched    PLASMA_TYPE=silver alpine
    # One of 20 hues in one of 20 homes comes in each of 25 kinds.
    ${found}=    Get Regexp Matches    ${said}    pace: searched, (\\d+) of (\\d+) lines, work (\\d+) ms    1    2    3
    Should Be Equal As Integers    ${found}[0][0]    25
    Should Be Equal As Integers    ${found}[0][1]    10000
    Should Be True    ${found}[0][2] <= ${ANSWER}    the search took ${found}[0][2] ms of work

Photos and pictures are shown
    [Documentation]    A JPEG of 12 megapixels and a PNG, from files, on a real window. What each shows is
    ...                said to VoiceOver, which the audit checks.
    [Tags]    case:plasma/production/images
    Watch The Tour    pictures    pace:

An app draws a chart of its own
    [Documentation]    Bars, lines, a filled area, dots and words, described by the app and drawn on a real
    ...                window. The audit checks that a drawing stays in its frame and says what it shows.
    [Tags]    case:plasma/production/custom
    Watch The Tour    drawing    pace:

Slow work shows progress and never freezes the screen
    [Documentation]    The tour counts the primes below 30 million on another thread, and says how far it is a
    ...                hundred times. Until it has them all, every wait is timed by the clock, from an event to
    ...                the screen that answers it. One of them is a press of Add One while the work goes on.
    [Tags]    case:plasma/production/waiting
    ${said}=    Watch The Tour    working    pace: work ended    PLASMA_PRESS=2
    ${found}=    Get Regexp Matches    ${said}    pace: work ended after (\\d+) ms, (\\d+) messages, longest (\\d+) ms, work (\\d+) ms    1    2    3    4
    ${took}    ${messages}    ${longest}    ${work}=    Set Variable    ${found}[0]
    Should Be Equal As Integers    ${messages}    100
    Should Be True    ${took} >= 1000    ${took} ms of work is too little to freeze a screen
    Should Be True    ${work} <= ${WAIT}    an answer took ${work} ms of the screen's own work
    # A Mac that is busy with other things makes both slower. A screen that waits for the work waits as long as it.
    Should Be True    ${longest} <= max(${WAIT}, ${took} / 10)    the screen didn't answer for ${longest} ms of the ${took}

*** Keywords ***
Prepare The Tour
    [Documentation]    Builds the tour, and has its own tests audit every screen: at once, as neither needs the other.
    Create Directory    ${SHOTS}
    Start Process    blood    test    examples/tour/core    cwd=${ROOT}    stderr=STDOUT    stdout=${SHOTS}/tour-tests.txt    alias=rules
    ${r}=    Run Process    blood    build    tour.mac.main    -o    target/tour-mac    cwd=${ROOT}    stderr=STDOUT
    Should Be Equal As Integers    ${r.rc}    0    ${r.stdout}
    # A bundle has its pictures in its resources; a program has them beside it.
    Copy Files    ${ROOT}/examples/tour/pictures/lake.jpg    ${ROOT}/examples/tour/pictures/moves.gif    ${ROOT}/examples/tour/icon.png    ${ROOT}/target/records
    ${r}=    Wait For Process    rules    timeout=300s
    ${said}=    Get File    ${SHOTS}/tour-tests.txt
    Log    ${said}
    Should Be Equal As Integers    ${r.rc}    0    a screen of the tour breaks a rule
    Should Contain    ${said}    failed=0

Watch The Tour
    [Documentation]    Opens the tour at a place, waits until it says `until`, leaves it up to be photographed,
    ...                and answers all it said.
    [Arguments]    ${place}    ${until}    @{with}
    ${said}=    Set Variable    ${SHOTS}/pace-${place}.txt
    Start Process    env    PLASMA_BEHIND\=1    PLASMA_PACE\=1    @{with}    ${TOUR}    --show    ${place}
    ...    alias=${place}    stderr=${said}
    TRY
        # Long enough for a Mac that is busy with much else. How long an answer may take is each test's to say.
        Wait Until Keyword Succeeds    300s    500ms    It Said    ${said}    ${until}
        Sleep    3s
        Process Should Be Running    ${place}
    FINALLY
        Terminate Process    ${place}
        ${text}=    Get File    ${said}
        Log    ${text}
    END
    RETURN    ${text}

It Said
    [Arguments]    ${file}    ${words}
    ${text}=    Get File    ${file}
    Should Contain    ${text}    ${words}
