*** Settings ***
Documentation     A day of use in a few minutes: the tour is used as somebody would in a day, two thousand presses,
...               and is as small and as quick at the end as at the start. Tagged case:plasma/SCENARIO/CASE for
...               the use cases in .garden/garden.toml it proves. That a fresh list scrolls smoothly and a fresh
...               window answers while slow work runs is proved in content.robot; here it is after the day.
Library           Process
Library           OperatingSystem
Library           String

*** Variables ***
${ROOT}           ${CURDIR}/../..
${TOUR}           ${ROOT}/target/tour-mac
${SHOTS}          ${ROOT}/target/shots
# One round of the tour, as the messages in examples/tour/core: each place in the sidebar, and there each
# button, stepper, line, filter, sort, fold, toast and section, the form with its alert and its sheet, then
# Settings and back.
${ROUND}          1:0 1:1 2 2 13:7 4 3 1:2 6:0 6:1 8:1 8:2 8:0 18:1 18:0 19:1 19:0 14 15 16 17 1:3 5:1 5:2 5:0 1:4 20:17 1:5 1:6 1:7 1:8 25 25 28:2 28:0 29 36 32 33:1 33:0 35 7:1 10:0 11:5 9:12 10:1 7:0
# The first rounds fill what macOS keeps for later, such as fonts and symbols. 44 more rounds are 2,068
# presses: one every 14 seconds for 8 hours.
${WARM}           10
# Where memory is measured: on the same screen, once AppKit has had a moment to take down what was there.
${IDLE}           1:0 pause:5000
${DAY}            24
# The last rounds of the day are timed one by one, beside a fresh tour that plays the same at the same time.
${TIMED}          20
${FRESH}          10
# How many times as much work an answer may take after the day as in the fresh tour.
${SLOWER}         ${1.5}
${PRESSES}        ${2000}
# What may be left of a day, in kB. AppKit notes on the window's own views what was ever in them, some 3 kB
# a press, and offers no way to clear that: about 7 MB. Pages that stayed would leave more than 3 GB.
${KB}             ${10240}
# How many of each there may be at the end, when one page shows: a page has at most some fifty.
${VIEWS}          ${150}
# As in content.robot: a frame, and how long an answer may take.
${FRAME}          ${16}
${WAIT}           ${250}

*** Test Cases ***
After a day of use the app is as small and as quick as it was
    [Documentation]    One window through it all: the rounds that warm it up, the list from end to end, the day, the
    ...                list again, and slow work with presses while it runs. Memory is what the app asked for and
    ...                hasn't given back. Times are the work of the thread the screen is on, as this Mac may be
    ...                busy with other things.
    [Tags]    case:plasma/production/steady    case:plasma/production/lists    case:plasma/production/waiting
    Build The Tour
    ${file}=    Set Variable    ${SHOTS}/day.txt
    ${rounds}=    Evaluate    '; '.join([$ROUND] * int($TIMED))
    ${new}=    Evaluate    '3* ' + '; '.join([$ROUND] * (int($FRESH) + 1)) + '; 1:0 pause:600000'
    ${script}=    Set Variable    ${WARM}* ${ROUND}; 1:4 scroll; ${IDLE}; ${DAY}* ${ROUND}; ${rounds}; 1:4 scroll; ${IDLE}; 1:7 21; 5* 2 3 pause:20
    Start Process    ${TOUR}    alias=day    stderr=${file}    env:PLASMA_BEHIND=1    env:PLASMA_PLAY=${script}
    Wait Until Keyword Succeeds    15 min    1s    Is Over    day    ${file}    play: scene 4 over
    Start Process    ${TOUR}    alias=fresh    stderr=${SHOTS}/fresh.txt    env:PLASMA_BEHIND=1    env:PLASMA_PLAY=${new}
    ${last}=    Evaluate    int($TIMED) + 8
    ${last_fresh}=    Evaluate    int($FRESH) + 1
    Wait Until Keyword Succeeds    15 min    2s    Is Over    fresh    ${SHOTS}/fresh.txt    play: scene ${last_fresh} over
    Process Should Be Running    fresh    the fresh app crashed
    Terminate Process    fresh
    Wait Until Keyword Succeeds    15 min    2s    Is Over    day    ${file}    play: scene ${last} over
    Process Should Be Running    day    the app crashed
    Wait Until Keyword Succeeds    2 min    2s    Is Over    day    ${file}    pace: work ended
    Sleep    3s
    Process Should Be Running    day    the app crashed
    ${said}=    Get File    ${file}
    Log    ${said}
    ${pid}=    Get Process Id    day
    ${held}=    Run Process    footprint    -p    ${pid}
    Log    ${held.stdout}
    # Scene 3 and the third from the end are the idle moments before the day and after it.
    ${scenes}=    Get Regexp Matches    ${said}    play: scene (\\d+) over, (\\d+) messages, (\\d+) kB in (\\d+) pieces, longest \\d+ ms, work (\\d+) ms    1    2    3    4    5
    Length Should Be    ${scenes}    ${last}
    ${presses}=    Evaluate    int($scenes[-3][1]) - int($scenes[2][1])
    ${more_kb}=    Evaluate    int($scenes[-3][2]) - int($scenes[2][2])
    ${more_pieces}=    Evaluate    int($scenes[-3][3]) - int($scenes[2][3])
    Log    ${presses} presses left ${more_kb} kB in ${more_pieces} pieces    console=True
    Should Be True    ${presses} >= ${PRESSES}
    Should Be True    ${more_kb} <= ${KB}    a day left ${more_kb} kB
    ${alive}=    Run Process    heap    ${pid}    stderr=STDOUT
    FOR    ${kind}    ${most}    IN    NSStackView    ${VIEWS}    NSTextField    ${VIEWS}    PlasmaLink    ${VIEWS}    NSToolbar    ${4}
        ${count}=    Evaluate    sum(int(l.split()[0]) for l in $alive.stdout.splitlines() if len(l.split()) > 3 and l.split()[3] == '${kind}')
        Log    ${count} ${kind} at the end of the day    console=True
        Should Be True    ${count} <= ${most}    ${count} of ${kind} are still there
    END
    # The page that shows has some, or this looked in the wrong place.
    Should Contain    ${alive.stdout}    NSStackView
    # The slowest answer of a round is a big page opening. How much work that is depends on what else the Mac
    # does, so it is compared with a fresh app at the same time, and by the median of the rounds.
    ${other}=    Get File    ${SHOTS}/fresh.txt
    Log    ${other}
    ${after}=    Evaluate    [int(s[4]) for s in $scenes[4:4 + int($TIMED)]]
    ${beside}=    Evaluate    [int(w) for w in re.findall(r'play: scene \\d+ over.* work (\\d+) ms', $other)][1:]    modules=re
    Length Should Be    ${beside}    ${FRESH}
    ${used}=    Evaluate    statistics.median($after)    modules=statistics
    ${unused}=    Evaluate    statistics.median($beside)    modules=statistics
    Log    a round's slowest answer took ${used} ms of work after the day, and ${unused} in a fresh app; the slowest of the day took ${scenes}[3][4]    console=True
    Should Be True    ${used} <= ${unused} * ${SLOWER}    after the day a round's slowest answer took ${used} ms of work, and ${unused} in a fresh app
    ${lists}=    Get Regexp Matches    ${said}    pace: scrolled (\\d+) lines, (\\d+) frames
    Length Should Be    ${lists}    2
    ${scrolls}=    Get Regexp Matches    ${said}    pace: scrolled 10000 lines, (\\d+) frames, longest \\d+ ms, work (\\d+) ms    1    2
    Log    a frame of the list took ${scrolls}[0][1] ms of work before the day and ${scrolls}[1][1] ms after    console=True
    Should Be True    ${scrolls}[1][0] > 900
    Should Be True    ${scrolls}[1][1] <= ${FRAME}    after the day a frame took ${scrolls}[1][1] ms of work
    # The presses of the last scene were answered while the work went on, well before it ended.
    Should Be True    ${scenes}[-1][4] <= ${WAIT}    while work ran an answer took ${scenes}[-1][4] ms
    ${order}=    Evaluate    $said.index('play: scene ${last} over') < $said.index('pace: work ended')
    Should Be True    ${order}    the presses waited for the work
    [Teardown]    Terminate All Processes

*** Keywords ***
Build The Tour
    Create Directory    ${SHOTS}
    ${r}=    Run Process    blood    build    tour.mac.main    -o    target/tour-mac    cwd=${ROOT}    stderr=STDOUT
    Should Be Equal As Integers    ${r.rc}    0    ${r.stdout}
    Copy Files    ${ROOT}/examples/tour/pictures/lake.jpg    ${ROOT}/examples/tour/pictures/moves.gif    ${ROOT}/examples/tour/icon.png    ${ROOT}/target/records

Is Over
    [Documentation]    Whether the app has said `words`, or has crashed, which ends the wait at once.
    [Arguments]    ${alias}    ${file}    ${words}
    ${running}=    Is Process Running    ${alias}
    IF    not ${running}    RETURN
    ${text}=    Get File    ${file}
    Should Contain    ${text}    ${words}
