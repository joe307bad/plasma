*** Settings ***
Documentation     Forms, choices, sheets and the keyboard, proved on the tour's Form. The tests use the app's own
...               controls and menus through PLASMA_DO, behind all other windows and without the keyboard, and
...               read back what the screen became. Each photographs the window with what stands over it.
Library           Process
Library           OperatingSystem
Library           String
Suite Setup       Prepare
Test Teardown     Terminate All Processes

*** Variables ***
${ROOT}           ${CURDIR}/../..
${TOUR}           ${ROOT}/target/tour-mac
${SHOTS}          ${ROOT}/target/shots
${PHONE_ID}       com.joebad.plasmatour

*** Test Cases ***
A form has several fields, and room for long text
    [Documentation]    Three fields are typed in, one of them over several lines. What was typed stays while
    ...                a switch and a menu change the page, and each field is read by its name when it is saved.
    [Tags]    case:plasma/production/fields
    ${was}=    Use The Tour    form    fields
    ...    type Title=Launch party; type Place=The roof; type Notes=Bring cake\\nand juice\\nand chairs; choose Actions/All day; choose Actions/Repeat/Every Week; choose Actions/Edit Notes
    Should Contain    ${was}    typed Title: Launch party
    Should Contain    ${was}    typed Place: The roof
    Should Contain    ${was}    typed Notes: Bring cake\nand juice\nand chairs
    ${saved}=    Use The Tour    form    fields-saved
    ...    type Title=Launch party; type Notes=Bring cake\\nand juice; choose Actions/Save; answer
    Should Contain    ${saved}    subtitle: Saved
    Should Contain    ${saved}    label: Title, value: Launch party
    Should Contain    ${saved}    label: Notes, value: Bring cake\nand juice

What is written in the editor is kept when its page is left
    [Documentation]    Words are typed in Writing's editor and never saved by hand. The view that is showing is chosen
    ...                again, which leads to its first page and takes the editor away. Back in Writing the words are there.
    [Tags]    case:plasma/production/fields
    ${left}=    Set Variable    ${SHOTS}/writing-left.txt
    Remove File    ${left}
    ${back}=    Use The Tour    writing    writing-kept
    ...    type Notes=A thought\\nthat nobody saved; choose View/Tour; say ${left}; choose Go/Writing
    ${first}=    Get File    ${left}
    Should Contain    ${first}    title: Welcome, subtitle:
    Should Contain    ${first}    menu View/Tour (on)
    Should Not Contain    ${first}    typed Notes:
    Should Contain    ${back}    title: Writing, subtitle:
    Should Contain    ${back}    typed Notes: A thought\nthat nobody saved

What was typed below the window's end is kept and saved
    [Documentation]    A page is built as far as it shows, but always as far as its last field. The notes are typed, the
    ...                window is made so low that they are out of sight, and the page is drawn again twice before it is saved.
    [Tags]    case:plasma/production/fields
    ${was}=    Use The Tour    form    fields-below
    ...    type Title=Launch party; type Notes=Bring cake; size 720x200; choose Actions/All day; choose Actions/Repeat/Every Week
    Should Contain    ${was}    typed Notes: Bring cake
    ${saved}=    Use The Tour    form    fields-below-saved
    ...    type Title=Launch party; type Notes=Bring cake; size 720x200; choose Actions/All day; choose Actions/Save; answer
    Should Contain    ${saved}    subtitle: Saved
    Should Contain    ${saved}    label: Notes, value: Bring cake

Words written in an editor below the window's end are kept and saved
    [Documentation]    The window is made low before anything is written, and the page is drawn again in it, so the editor
    ...                begins out of sight. What is typed there stays while the page is drawn once more, the keyboard
    ...                still finds it, and it is saved as it was written.
    [Tags]    case:plasma/production/fields
    ${was}=    Use The Tour    form    editor-below
    ...    size 720x200; choose Actions/All day; type Notes=# Bring\\n- **cake**; choose Actions/Repeat/Every Week; choose Actions/Edit Notes
    Should Contain    ${was}    chosen: 2
    Should Contain    ${was}    typed Notes: # Bring\n- **cake**
    Should Contain    ${was}    keyboard: Notes
    ${saved}=    Use The Tour    form    editor-below-saved
    ...    size 720x200; choose Actions/All day; type Title=Launch party; type Notes=# Bring\\n- **cake**; choose Actions/Repeat/Every Week; choose Actions/Save; answer
    Should Contain    ${saved}    subtitle: Saved
    Should Contain    ${saved}    label: Notes, value: # Bring\n- **cake**
    Should Contain    ${saved}    typed Notes: # Bring\n- **cake**

Each tool of the editor is one step to undo
    [Documentation]    Bold is pressed on the toolbar. Then Italic and Heading, or two Undos, arrive together, as keys do
    ...                that waited while the app was busy. Two Undos take back exactly two tools, and Redo brings one back.
    [Tags]    case:plasma/production/fields
    ${bold}=    Said File    undo-bold
    ${kept}=    Said File    undo-kept
    ${again}=    Said File    undo-again
    ${last}=    Use The Tour    writing    undo
    ...    type Notes=; edit type plain words; edit select 6 11; edit press Bold; say ${bold}; edit key cmd+i & key cmd+h & key cmd+z & key cmd+z; say ${kept}; edit key cmd+shift+z; say ${again}; edit key cmd+z & key cmd+z
    Notes Should Be    ${bold}    plain **words**
    Notes Should Be    ${kept}    plain **words**
    Notes Should Be    ${again}    plain ***words***
    Should Match Regexp    ${last}    (?m)^typed Notes: plain words$

The editor stays as it was when its page is drawn again
    [Documentation]    A word is made bold and the editor fills the window. A switch elsewhere on the form changes the page, and
    ...                the same word is still selected, the window still filled, and Undo still takes back the bold. In
    ...                Writing, choosing the place that shows draws its page again too.
    [Tags]    case:plasma/production/fields
    ${before}=    Said File    redraw-before
    ${after}=    Said File    redraw-after
    ${undone}=    Use The Tour    form    redraw
    ...    edit type one two; edit select 4 7; edit press Bold; edit key F11; say ${before}; choose Actions/All day; say ${after}; edit key cmd+z
    FOR    ${file}    ${all_day}    IN    ${before}    false    ${after}    true
        ${said}=    Get File    ${file}
        Should Contain    ${said}    label: All day, on: ${all_day}
        Notes Should Be    ${file}    one **two**
        Should Match Regexp    ${said}    (?m)^editor Notes: selected 6 9, full screen$
        Should Match Regexp    ${said}    (?m)^sidebar: away$
        Should Match Regexp    ${said}    (?m)^keyboard: Notes$
    END
    Should Match Regexp    ${undone}    (?m)^typed Notes: one two$
    Should Match Regexp    ${undone}    (?m)^editor Notes: selected \\d+ \\d+, full screen$
    ${drawn}=    Said File    redraw-writing
    ${undone}=    Use The Tour    writing    redraw-writing-undone
    ...    type Notes=; edit type one two; edit select 4 7; edit press Bold; edit key F11; choose Go/Writing; say ${drawn}; edit key cmd+z
    ${said}=    Get File    ${drawn}
    # The app was given the words while they were typed, but the page only has them once it is drawn again.
    Should Contain    ${said}    label: Notes, value: one **two**
    Should Match Regexp    ${said}    (?m)^editor Notes: selected 6 9, full screen$
    Should Match Regexp    ${undone}    (?m)^typed Notes: one two$

A page left while its editor fills the window gives the window back
    [Documentation]    The window is low, so scrolling to the editor's old place would show: the page that comes next has to
    ...                begin at its top, with the sidebar beside it. Back in Writing the words are there, in the page.
    [Tags]    case:plasma/production/fields
    ${full}=    Said File    left-full
    ${left}=    Said File    left-welcome
    ${back}=    Use The Tour    writing    left-back
    ...    size 720x200; type Notes=; edit type A thought; edit key F11; say ${full}; choose Go/Welcome; say ${left}; choose Go/Writing
    ${said}=    Get File    ${full}
    Should Match Regexp    ${said}    (?m)^editor Notes: selected 9 9, full screen$
    Should Match Regexp    ${said}    (?m)^sidebar: away$
    ${said}=    Get File    ${left}
    Should Contain    ${said}    title: Welcome, subtitle:
    Should Not Contain    ${said}    editor Notes:
    Should Match Regexp    ${said}    (?m)^sidebar: shown$
    Should Match Regexp    ${said}    (?m)^scrolled: 0$
    Should Contain    ${back}    title: Writing, subtitle:
    Should Match Regexp    ${back}    (?m)^typed Notes: A thought$
    Should Match Regexp    ${back}    (?m)^editor Notes: selected \\d+ \\d+$
    Should Match Regexp    ${back}    (?m)^sidebar: shown$

Switches, menus and dates can be chosen
    [Documentation]    A switch is turned, a menu chosen from and two dates set, and an event can't end before it starts.
    [Tags]    case:plasma/production/choices
    ${was}=    Use The Tour    form    choices
    ...    choose Actions/All day; choose Actions/Repeat/Every Month; date Starts=2027-03-01; date Ends=2027-03-04; choose Actions/Change Ends
    Should Contain    ${was}    label: All day, on: true
    Should Contain    ${was}    menu Actions/Repeat/Every Month (on)
    Should Contain    ${was}    chosen: 3
    Should Contain    ${was}    keyboard: Ends
    Should Match Regexp    ${was}    label: Starts, value: Day \\{ number: 740346 \\}
    Should Match Regexp    ${was}    label: Ends, value: Day \\{ number: 740349 \\}
    ${early}=    Use The Tour    form    choices-early    date Ends=2027-03-04; date Starts=2027-05-01
    Should Match Regexp    ${early}    label: Ends, value: Day \\{ number: 740407 \\}

Sheets and alerts ask for what's needed
    [Documentation]    A sheet asks for a guest and says when the name is missing, an alert asks before saving
    ...                without guests, and clearing the form asks first and then empties what was typed too.
    [Tags]    case:plasma/production/sheets
    ${sheet}=    Use The Tour    form    sheet    type Title=Launch party; choose Actions/Add Guest; type Name=Ada; choose Actions/Comes as/Speaker
    Should Contain    ${sheet}    Sheet { title: Add Guest
    Should Contain    ${sheet}    keyboard: Name
    Should Contain    ${sheet}    typed Title: Launch party
    Should Contain    ${sheet}    menu Go/Welcome (dimmed)
    ${missing}=    Use The Tour    guest    sheet-alert    choose Actions/Add
    Should Contain    ${missing}    question: The guest needs a name
    ${added}=    Use The Tour    form    sheet-added
    ...    type Title=Launch party; choose Actions/Add Guest; choose Actions/Add; answer; type Name=Ada; choose Actions/Comes as/Speaker; choose Actions/Add
    Should Contain    ${added}    text: Ada, speaker
    Should Contain    ${added}    sheet: Option.None
    Should Contain    ${added}    typed Title: Launch party
    ${asks}=    Use The Tour    form    alert    type Title=Launch party; choose Actions/Save
    Should Contain    ${asks}    question: Save without guests?
    ${no}=    Use The Tour    form    alert-cancelled    type Title=Launch party; choose Actions/Save; cancel
    Should Contain    ${no}    subtitle: Not saved yet
    ${clear}=    Use The Tour    form    clear-asks    type Title=Launch party; choose Actions/Clear
    Should Contain    ${clear}    typed Title: Launch party
    ${kept}=    Use The Tour    form    clear-cancelled    type Title=Launch party; choose Actions/Clear; cancel
    Should Contain    ${kept}    typed Title: Launch party
    ${cleared}=    Use The Tour    form    clear-answered    type Title=Launch party; choose Actions/Clear; answer
    Should Match Regexp    ${cleared}    (?m)^typed Title: $

A small field in a line of links narrows what is below it while somebody types
    [Documentation]    Letter by letter, as somebody types. The cursor stays in it, where it was, each time the page is drawn again; the
    ...                other choices in the line count too; and with the field empty everything is back.
    [Tags]    case:plasma/production/filter
    ${typing}=    Said File    find-typing
    ${filtered}=    Said File    find-filtered
    ${none}=    Said File    find-none
    ${steps}=    Catenate    SEPARATOR=;${SPACE}
    ...    choose Actions/Find Tasks    type Find Tasks=DRAW    say ${typing}
    ...    type Find Tasks=Draw iPh    say ${none}    type Find Tasks=iPh    say ${filtered}
    ...    choose Actions/Show/Done    type Find Tasks=it    choose Actions/Show/All
    ${said}=    Use The Tour    table    find-tasks    ${steps}
    ${typing}=    Get File    ${typing}
    Should Contain    ${typing}    keyboard: Find Tasks
    Should Contain    ${typing}    title: Draw it on a Mac
    Should Contain    ${typing}    title: Draw it on an iPhone
    Should Not Contain    ${typing}    title: Write the screen
    Should Contain    ${typing}    reads: 2 found
    ${none}=    Get File    ${none}
    Should Contain    ${none}    reads: 0 found
    ${filtered}=    Get File    ${filtered}
    Should Contain    ${filtered}    keyboard: Find Tasks
    Should Contain    ${filtered}    title: Draw it on an iPhone
    Should Not Contain    ${filtered}    title: Draw it on a Mac
    # "Write the screen" has it too.
    Should Contain    ${said}    reads: 3 found
    Should Contain    ${said}    typed Find Tasks: it

Everything on a Mac has a menu item or a key
    [Documentation]    Plasma's tests check that every kind of control has a menu item. Here the menu bar of
    ...                each screen has one for its controls, and choosing them does what the controls do. Two of Plasma's own
    ...                tests are about menu items: one for the controls, and one for the links in what somebody wrote.
    [Tags]    case:plasma/production/keyboard
    ${r}=    Run Process    blood    test    core    -k    menu item    cwd=${ROOT}    stderr=STDOUT
    Log    ${r.stdout}
    Should Be Equal As Integers    ${r.rc}    0
    Should Contain    ${r.stdout}    picked=2
    FOR    ${name}    IN
    ...    every kind of control has a menu item
    ...    a link in what somebody wrote has a menu item that opens it
        ${one}=    Run Process    blood    test    core    -k    ${name}    cwd=${ROOT}    stderr=STDOUT
        Should Be Equal As Integers    ${one.rc}    0    ${one.stdout}
        Should Contain    ${one.stdout}    picked=1
    END
    ${form}=    Use The Tour    form    keyboard-form    choose Actions/Edit Notes
    Should Contain    ${form}    keyboard: Notes
    FOR    ${item}    IN    View/Settings    Go/Back    Go/Welcome    Actions/Save    Actions/Clear    Actions/Edit Title    Actions/Edit Place    Actions/Edit Notes
    ...    Actions/All day    Actions/Change Starts    Actions/Change Ends    Actions/Repeat/Never    Actions/Add Guest
        Should Contain    ${form}    menu ${item}
    END
    ${controls}=    Use The Tour    controls    keyboard-controls    choose Actions/Add One; choose Actions/Count/Increase; choose Actions/Edit Your Name; type Your Name=Ada; choose Actions/Greet
    Should Contain    ${controls}    2 of 10
    Should Contain    ${controls}    Hello, Ada!
    ${table}=    Use The Tour    table    keyboard-table    choose Actions/Tasks/Number; choose Actions/Task/Draw it on a Mac; choose Actions/Show/Left; choose Go/Sections; choose Actions/Sections/Notes; choose Go/Table
    Should Contain    ${table}    title: Table, subtitle: 1 of 3 left
    Should Contain    ${table}    menu Actions/Show/Left (on)
    ${settings}=    Use The Tour    welcome    keyboard-settings    choose View/Settings; choose Actions/Remind me; choose Actions/Goal/Decrease
    Should Contain    ${settings}    label: Remind me, on: false
    Should Contain    ${settings}    label: Goal, value: 9

An iPhone asks with the same forms, choices and sheets
    [Documentation]    The Form in an iOS 26 simulator: its fields, an option chosen from a menu, the sheet, what it
    ...                says when the name is missing, and the questions before saving and clearing. A name that is
    ...                typed reaches the app. The app must still run after each, and every screen is audited at
    ...                three text sizes. Needs Xcode 26 or later.
    [Tags]    case:plasma/production/fields    case:plasma/production/choices    case:plasma/production/sheets
    ${sdk}=    Run Process    xcrun    --sdk    iphonesimulator    --show-sdk-version    stderr=STDOUT
    Skip If    ${sdk.rc} != 0 or int($sdk.stdout.strip().split('.')[0]) < 26    needs Xcode 26 or later, with its iOS SDK
    ${r}=    Run Process    sh    phone/bundle.sh    tour.phone    tour_main    Plasma Tour    ${PHONE_ID}    1.0    1    sim    target/phone    examples/tour/icon.png
    ...    cwd=${ROOT}    stderr=STDOUT
    Log    ${r.stdout}
    Should Be Equal As Integers    ${r.rc}    0    the iPhone tour didn't build
    ${r}=    Run Process    sh    phone/photograph.sh    target/phone/Plasma Tour.app    ${PHONE_ID}    ${SHOTS}
    ...    tour-iphone-form\=form    tour-iphone-sheet\=guest    tour-iphone-alert\=untitled
    ...    tour-iphone-chosen\=guest|-PlasmaChoose|Comes as/1    tour-iphone-missing\=guest|-PlasmaPress|34    tour-iphone-clear\=form|-PlasmaChoose|Clear
    ...    tour-iphone-typed\=controls|-PlasmaType|Ada Byron|-PlasmaPress|4
    ...    cwd=${ROOT}    stderr=STDOUT    timeout=900s
    Log    ${r.stdout}
    Should Be Equal As Integers    ${r.rc}    0    the app ended, or its layout breaks a guideline
    # What was typed has to reach the app, not only the picture: it says who it greets.
    ${said}=    Get File    ${SHOTS}/tour-iphone-typed.log
    Should Contain    ${said}    greets: Ada Byron    the name typed in the field didn't reach the app: ${said}
    FOR    ${name}    IN    form    sheet    alert    chosen    missing    clear    typed
        File Should Exist    ${SHOTS}/tour-iphone-${name}.png
        Log    <img src="${SHOTS}/tour-iphone-${name}.png" width="300">    html=yes
    END

*** Keywords ***
Prepare
    # Behind all others, and never with the keyboard: somebody may be working here.
    Set Environment Variable    PLASMA_BEHIND    1
    Create Directory    ${SHOTS}
    ${r}=    Run Process    blood    build    tour.mac.main    -o    target/tour-mac    cwd=${ROOT}    stderr=STDOUT
    Should Be Equal As Integers    ${r.rc}    0    ${r.stdout}

Said File
    [Documentation]    Where a `say` in the middle of the steps writes, with nothing there from an earlier run.
    [Arguments]    ${name}
    ${file}=    Set Variable    ${SHOTS}/${name}.txt
    Remove File    ${file}
    RETURN    ${file}

Notes Should Be
    [Documentation]    What the editor held when the tour wrote this file: exactly these words.
    [Arguments]    ${file}    ${words}
    ${said}=    Get File    ${file}
    ${exact}=    Regexp Escape    ${words}
    Should Match Regexp    ${said}    (?m)^typed Notes: ${exact}$

Use The Tour
    [Documentation]    Opens the tour at a place, takes the steps, photographs it and gives what it says it shows.
    [Arguments]    ${place}    ${name}    ${steps}
    ${said}=    Set Variable    ${SHOTS}/${name}.txt
    Remove File    ${said}
    Start Process    ${TOUR}    --show    ${place}    alias=${name}    env:PLASMA_DO=${steps}; say ${said}    stderr=${SHOTS}/${name}.err
    Wait Until Created    ${said}    20s
    Process Should Be Running    ${name}    a step couldn't be taken: see ${name}.err
    # A sheet or an alert has come down by then.
    Sleep    0.7s
    ${pid}=    Get Process Id    ${name}
    ${r}=    Run Process    python3    ${CURDIR}/photograph.py    ${pid}    ${SHOTS}/${name}.png    stderr=STDOUT
    Should Be Equal As Integers    ${r.rc}    0    ${r.stdout}
    Log    <img src="${SHOTS}/${name}.png" width="700">    html=yes
    Terminate Process    ${name}
    ${text}=    Get File    ${said}
    RETURN    ${text}
