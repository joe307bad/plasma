*** Settings ***
Documentation     The tour on a Mac as people use it who can't see it, can't see it well, or read another language. VoiceOver's
...               own tree of elements is read and pressed from inside the app, behind all other windows.
Library           everyone.py
Suite Setup       The Tour Is Ready On A Mac
Suite Teardown    Close Everything
Test Teardown     Close The Tour

*** Test Cases ***
VoiceOver has a name for everything on a Mac
    [Documentation]    On every page each control, field and picture has a name, the page's title is a heading, and what only
    ...                decorates, such as the sidebar's symbols, isn't said.
    [Tags]    case:plasma/production/voiceover
    Open The Tour
    Everything Has A Name
    Keep A Picture    names

An event is made with VoiceOver alone on a Mac
    [Documentation]    From the sidebar to a saved event with a guest: every step goes through what VoiceOver finds and can do.
    ...                What is missing is asked for in an alert, which VoiceOver says too.
    [Tags]    case:plasma/production/voiceover
    Open The Tour
    VoiceOver Goes To    Form
    VoiceOver Presses    Save
    VoiceOver Says    The event needs a title
    VoiceOver Presses    OK
    VoiceOver Types    Title    Launch party
    VoiceOver Types    Place    The roof
    VoiceOver Presses    Add Guest
    VoiceOver Types    Name    Ada Lovelace
    VoiceOver Presses    Add
    VoiceOver Says    Ada Lovelace, guest
    VoiceOver Presses    Save
    VoiceOver Says    Saved
    Keep A Picture    event
    VoiceOver Goes To    Table
    VoiceOver Presses    Checked: not yet, in progress
    VoiceOver Says    1 of 3 left
    VoiceOver Goes To    Controls
    VoiceOver Presses    Add One
    VoiceOver Says    1 of 10

A limit is set beside a chart on a Mac
    [Documentation]    Both limits are dragged by their knobs, with events of the app's own, so nobody's pointer moves. The range, the
    ...                dots and the words follow once it is let go, and one limit never passes the other.
    [Tags]    case:plasma/production/limits
    Open The Tour
    VoiceOver Goes To    Drawing
    A Limit Is Dragged    At Most    9    12    12
    VoiceOver Says    At Most: 12 km    Fine on 6 of 7 days    A day is fine from 4 to 12 kilometres
    Keep A Picture    limit-most
    A Limit Is Dragged    At Least    4    8    12
    VoiceOver Says    At Least: 8 km    Fine on 3 of 7 days
    Keep A Picture    limit-least
    A Limit Is Dragged    At Most    12    2    12
    VoiceOver Says    At Most: 8 km    Fine on 1 of 7 days
    # The app keeps it where it is, so nothing is drawn again.
    A Limit Is Dragged    At Most    8    3    12
    The Knob Of A Limit Is At    At Most    8    12
    VoiceOver Turns    At Least    down
    VoiceOver Says    At Least: 7 km    Fine on 2 of 7 days
    VoiceOver Turns    At Least    up
    VoiceOver Says    At Least: 8 km    Fine on 1 of 7 days

Fields say what they are to VoiceOver on a Mac
    [Tags]    case:plasma/production/fields
    Open The Tour
    VoiceOver Goes To    Form
    Fields Say What They Are    Title    Place    Notes
    VoiceOver Presses    Add Guest
    Fields Say What They Are    Name    Email
    Keep A Picture    fields

Keys typed in a line of links' small field narrow what is below it on a Mac
    [Documentation]    Real keys, a letter at a time, in the window's own queue. Command-F leads to the field, each letter draws the page again, the
    ...                cursor stays in the middle of a word, and Escape brings everything back. VoiceOver is told how much was found.
    [Tags]    case:plasma/production/filter
    Open The Tour
    VoiceOver Goes To    Table
    Keys Are Pressed    command-f
    Keys Are Pressed    draw it on a    left    left    left    left    left
    VoiceOver Says    draw it on a    Draw it on a Mac    Draw it on an iPhone
    VoiceOver Does Not Say    Write the screen
    Keep A Picture    find
    Keys Are Pressed    x
    VoiceOver Says    draw itx on a
    VoiceOver Does Not Say    Draw it on a Mac    Draw it on an iPhone
    Keys Are Pressed    escape
    VoiceOver Says    Write the screen    Draw it on a Mac    Draw it on an iPhone
    VoiceOver Was Told    2 found    0 found

Small pictures stand side by side on a Mac, and one shows as large as the window
    [Documentation]    As many on a line as the window has room for. Pressed, one is shown large with what it is and which of them, the
    ...                arrows lead to the others, and Escape or Close back to the same place on the page. Real keys, in the window's own queue.
    [Tags]    case:plasma/production/viewer-mac
    Open The Tour With    film.mov    Step 1.png    Step 2.png    Step 3.png    Step 4.png    Step 5.png    Step 6.png    Step 7.png
    Side By Side Are    1300    5    2
    Side By Side Are    900    3    3    1
    Keep A Picture    small
    Remember Where Is    Step 3.png
    VoiceOver Presses    Step 3.png
    VoiceOver Says    Step 3.png, 3 of 7    Previous Picture    Next Picture    Close
    VoiceOver Does Not Say    Give It Files
    Keep A Picture    large
    Keys Are Pressed    right
    VoiceOver Says    Step 4.png, 4 of 7
    Keys Are Pressed    left    left    left
    VoiceOver Says    Step 1.png, 1 of 7
    Keys Are Pressed    left
    VoiceOver Says    Step 1.png, 1 of 7
    VoiceOver Presses    Next Picture
    VoiceOver Says    Step 2.png, 2 of 7
    VoiceOver Was Told    Step 4.png, 4 of 7    Step 2.png, 2 of 7
    Keys Are Pressed    escape
    VoiceOver Says    Give It Files
    Is Where It Was    Step 3.png
    VoiceOver Presses    Step 7.png
    VoiceOver Says    Step 7.png, 7 of 7
    VoiceOver Presses    Close
    Is Where It Was    Step 3.png

A page that became shorter below a picture on a Mac is never shown past its end
    [Documentation]    The window is made larger while the picture fills it, so the page no longer has to be scrolled.
    [Tags]    case:plasma/production/viewer-mac
    Open The Tour With    Step 1.png    Step 2.png    Step 3.png    Step 4.png    Step 5.png    Step 6.png    Step 7.png
    Side By Side Are    900    3    3    1
    The Page Is Scrolled To Its End
    VoiceOver Presses    Step 7.png
    The Window Is    1300    1000
    Keys Are Pressed    escape
    Side By Side Are In Sight    7
    Keep A Picture    large-shorter

A video fills the window or the screen on a Mac, and plays on
    [Documentation]    With a button or Escape it goes back, one step at a time, and it is never begun again. The window that is as
    ...                big as the screen opens behind all others here, so nobody's work is covered.
    [Tags]    case:plasma/production/viewer-mac
    Open The Tour With    long.mov
    The Video Plays
    The Video Goes On    in the page
    VoiceOver Presses    Fill the Window, long.mov
    The Video Goes On    in the window
    VoiceOver Does Not Say    Give It Files
    Keep A Picture    film-window
    VoiceOver Presses    Fill the Screen
    The Video Goes On    on the screen
    Keys Are Pressed    escape
    The Video Goes On    in the window
    Keys Are Pressed    escape
    The Video Goes On    in the page
    VoiceOver Says    Give It Files
    VoiceOver Presses    Fill the Screen, long.mov
    The Video Goes On    on the screen
    VoiceOver Presses    Close
    The Video Goes On    in the page

A moving picture plays on a Mac until it is paused, and stands still for who asked for less motion
    [Documentation]    Measured in pictures of it, one after the other. VoiceOver reads what it shows, and what its button does next.
    [Tags]    case:plasma/production/moving-mac
    Open The Tour
    VoiceOver Goes To    Pictures
    # Scrolls to it first: the system has only what is near the part of a page that shows.
    It Moves    A ball goes from side to side
    VoiceOver Says    A ball goes from side to side    Pause A ball goes from side to side
    VoiceOver Presses    Pause A ball goes from side to side
    It Stands Still    A ball goes from side to side
    # A picture as large as there is room for is over it, and the page is drawn again as that one goes.
    VoiceOver Presses    A lake
    VoiceOver Presses    Close
    It Stands Where It Stood    A ball goes from side to side
    VoiceOver Presses    Play A ball goes from side to side
    It Moves    A ball goes from side to side
    VoiceOver Presses    A lake
    VoiceOver Presses    Close
    It Moves    A ball goes from side to side
    Keep A Picture    moving
    Open The Tour    motion=less
    VoiceOver Goes To    Pictures
    It Stands Still    A ball goes from side to side
    VoiceOver Says    A ball goes from side to side    Play A ball goes from side to side
    VoiceOver Presses    Play A ball goes from side to side
    It Moves    A ball goes from side to side

Text is easy to read on a Mac, light and dark
    [Documentation]    Measured in pictures of the window: every text stands out from what is behind it by 4.5 to 1.
    [Tags]    case:plasma/production/contrast
    [Template]    Text Stands Out On
    FOR    ${place}    IN    Controls    Table    Form    List    Settings    Sections    Writing    Tabs
        ${place}    light
        ${place}    dark
    END

Text is easier still on a Mac with more contrast asked for
    [Documentation]    The same with Increase Contrast, where every text stands out by 7 to 1.
    [Tags]    case:plasma/production/contrast
    [Template]    Text Stands Out On
    FOR    ${place}    IN    Controls    Table    Form    List    Settings    Sections
        ${place}    light    more
        ${place}    dark    more
    END

The whole tour is in Arabic on a Mac
    [Documentation]    Every page, every name that VoiceOver says and every menu is in Arabic, Plasma's own words too, and the
    ...                window runs from right to left: the sidebar, a table's columns, and titles.
    [Tags]    case:plasma/production/languages
    Open The Tour    Arabic
    The Menus Are In Arabic
    Nothing Is Left In English    Welcome    Controls    Sections    Drawing    Waiting    Files    Writing    Form    Tabs    Table
    Runs From Right To Left    Table    All    Left    Done
    Runs From Right To Left    Task    Written    Checked    State
    Keep A Picture    arabic-table

An event is made in Arabic on a Mac
    [Tags]    case:plasma/production/languages
    Open The Tour    Arabic
    VoiceOver Goes To    Form
    VoiceOver Types    Title    Launch party
    VoiceOver Presses    Add Guest
    VoiceOver Types    Name    Layla Haddad
    VoiceOver Presses    Add
    VoiceOver Says    Layla Haddad, guest
    VoiceOver Presses    Save
    VoiceOver Says    Saved
    Keep A Picture    arabic-event

*** Keywords ***
Text Stands Out On
    [Arguments]    ${place}    ${tone}    ${contrast}=as usual
    Open The Tour At    ${place}    ${contrast}
    Text Stands Out    ${place}    ${tone}    ${contrast}
