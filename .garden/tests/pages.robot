*** Settings ***
Documentation     A page shows before what nobody sees of it is there: its menus, and the lines just out of sight. These
...               do what a quick person does at that very moment. A helper in the app, pages/pages.m, makes the presses
...               and keys, behind all other windows and without the pointer or the keyboard.
Library           Process
Library           OperatingSystem
Suite Setup       Prepare
Test Teardown     Terminate All Processes

*** Variables ***
${ROOT}           ${CURDIR}/../..
${SHOTS}          ${ROOT}/target/shots

*** Test Cases ***
A page's menus are its own when nothing happens after it shows
    [Documentation]    Somebody opens another page and does nothing more. What a click on the menu bar or VoiceOver finds is
    ...                that page's command, not the one of the page before.
    [Tags]    case:plasma/production/keyboard
    The Pages Say    menus    Beta has Run Beta (on)

A key pressed straight after a page change reaches the new page
    [Documentation]    Command-Return means something else on each page. It waits in line behind the press that changes
    ...                the page, so it comes before the app has had any rest.
    [Tags]    case:plasma/production/keyboard
    The Pages Say    key    Beta: Ran Beta

Of two pages opened quickly only the last one's menus are built
    [Tags]    case:plasma/production/keyboard
    The Pages Say    quick    Gamma has Run Gamma (on); built: Run Gamma

A page that is scrolled as soon as it shows has no empty lines
    [Documentation]    When it shows, every line in sight is there, and those just out of sight before anything else happens.
    [Tags]    case:plasma/production/mac
    The Pages Say    scroll    when it shows: 0 empty in sight, 0 near it    scrolled at once: 0 empty in sight    scrolled far: at 1500, 0 empty in sight, 0 near it

A page whose window is made bigger as soon as it shows has no empty lines
    [Tags]    case:plasma/production/mac
    The Pages Say    size    bigger: 900 high, 0 empty in sight, 0 near it

A page is where it was left when it comes back, and stays there
    [Documentation]    The lines that come after it shows don't move it.
    [Tags]    case:plasma/production/mac
    The Pages Say    place    left at 1500, back at 1500, then 1500, 0 empty in sight

The sidebar goes with a page that has none, and comes back with its rows
    [Tags]    case:plasma/production/mac
    The Pages Say    sidebar    Alpha: 3 rows, wide    Gamma: away    Beta: 3 rows, wide

Words in a table's columns can be read whole
    [Documentation]    A column is as wide as its longest words and its name. Only words that would take the first column's
    ...                room end in dots, and say the rest in a tip.
    [Tags]    case:plasma/production/mac
    The Pages Say    words    many words, 0 cut off, 1 too long for any column and with a tip, room for the first column

*** Keywords ***
Prepare
    Set Environment Variable    PLASMA_BEHIND    1
    Create Directory    ${SHOTS}
    ${r}=    Run Process    blood    build    pages.main    -o    target/pages    cwd=${ROOT}    stderr=STDOUT
    Should Be Equal As Integers    ${r.rc}    0    ${r.stdout}
    ${r}=    Run Process    xcrun    --sdk    macosx    clang    -fobjc-arc    -dynamiclib    -framework    AppKit    .garden/tests/pages/pages.m    -o    target/pages.dylib    cwd=${ROOT}    stderr=STDOUT
    Should Be Equal As Integers    ${r.rc}    0    ${r.stdout}

The Pages Say
    [Documentation]    Opens the app, plays the scene, and gives what it said: exactly these lines.
    [Arguments]    ${scene}    @{lines}
    ${said}=    Set Variable    ${SHOTS}/pages-${scene}.txt
    Remove File    ${said}
    ${app}=    Start Process    ${ROOT}/target/pages    stderr=${said}    env:DYLD_INSERT_LIBRARIES=${ROOT}/target/pages.dylib    env:PAGES_DO=${scene}
    Wait Until Keyword Succeeds    30s    0.2s    It Is Done    ${said}
    ${r}=    Run Process    python3    ${CURDIR}/photograph.py    ${app.pid}    ${SHOTS}/pages-${scene}.png    stderr=STDOUT
    Should Be Equal As Integers    ${r.rc}    0    ${r.stdout}
    Log    <img src="${SHOTS}/pages-${scene}.png" width="700">    html=yes
    ${text}=    Get File    ${said}
    ${all}=    Evaluate    [l for l in $text.splitlines() if l and l != 'done']
    Should Be Equal    ${all}    ${lines}

It Is Done
    [Arguments]    ${file}
    ${text}=    Get File    ${file}
    Should Contain    ${text}    done
