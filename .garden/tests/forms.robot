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

Everything on a Mac has a menu item or a key
    [Documentation]    Plasma's tests check that every kind of control has a menu item. Here the menu bar of
    ...                each screen has one for its controls, and choosing them does what the controls do.
    [Tags]    case:plasma/production/keyboard
    ${r}=    Run Process    blood    test    core    -k    menu item    cwd=${ROOT}    stderr=STDOUT
    Log    ${r.stdout}
    Should Be Equal As Integers    ${r.rc}    0
    Should Contain    ${r.stdout}    picked=1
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
