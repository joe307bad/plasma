*** Settings ***
Documentation     The tour on an iPhone as people use it who can't see it, can't see it well, or read another language. VoiceOver's
...               own tree of elements is read, tapped and typed in through XCUITest, in a simulator.
Library           everyone.py
Suite Setup       The Tour Is Ready On An iPhone
Suite Teardown    Close Everything
Test Teardown     Close The Tour

*** Variables ***
${FAILED}         Couldn't sync: the server didn't answer

*** Test Cases ***
VoiceOver has a name for everything on an iPhone
    [Documentation]    On every page each control, field and picture has a name, each page says where it is, and what only
    ...                decorates isn't said.
    [Tags]    case:plasma/production/voiceover
    Open The Tour
    Everything Has A Name
    Keep A Picture    names

An event is made with VoiceOver alone on an iPhone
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
    VoiceOver Presses    Draw it on a Mac, Checked: not yet, in progress
    VoiceOver Says    1 of 3 left
    VoiceOver Goes To    Controls
    VoiceOver Presses    Add One
    VoiceOver Says    1 of 10

A limit is set beside a chart on an iPhone
    [Documentation]    Both limits are dragged by their knobs, as a finger does it. The range, the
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
    # Fast, without waiting for the page to see that it isn't scrolled.
    A Limit Is Dragged    At Most    8    11    12    fast
    VoiceOver Says    At Most: 11 km

Fields say what they are to VoiceOver on an iPhone
    [Tags]    case:plasma/production/fields
    Open The Tour
    VoiceOver Goes To    Form
    Fields Say What They Are    Title    Place    Notes
    VoiceOver Presses    Add Guest
    Fields Say What They Are    Name    Email
    Keep A Picture    fields

A small field in a line of links narrows what is below it while somebody types on an iPhone
    [Documentation]    Typed on the iPhone's own keyboard, a letter at a time: each one draws the page again, and the next still gets there.
    [Tags]    case:plasma/production/filter
    Open The Tour
    VoiceOver Goes To    Table
    VoiceOver Types    Find Tasks    draw it on an iph
    VoiceOver Says    Draw it on an iPhone    draw it on an iph
    VoiceOver Does Not Say    Write the screen    Draw it on a Mac
    Keep A Picture    find
    VoiceOver Presses    Clear text
    VoiceOver Says    Write the screen    Draw it on a Mac    Draw it on an iPhone

Something pressed while a letter is being put together counts, and so does the letter
    [Documentation]    As a Japanese keyboard does it. The page waits for the letter when nothing was pressed, and no longer than that.
    [Tags]    case:plasma/production/filter
    A Press While A Letter Is Put Together Keeps Both    iph    Number    Draw it on an iPhone    Write the screen

A message shows over a picture that fills an iPhone's screen, and both lead back to the page
    [Documentation]    Every second sync of the tour fails, which is said until somebody dismisses it: while a picture is over the page,
    ...                and then one that was there before the picture and is still there after it.
    [Tags]    case:plasma/production/viewer-phone
    Open The Tour
    # SHOW, a moment later the tour's Sync, and another once the first one's toast is gone by itself.
    The Tour Does By Itself    pictures    message 4294967288    @{{['wait'] * 8}}    message 15    @{{['wait'] * 26}}    message 15
    Fills The Screen    A lake, 1 of 2
    Sleep    6s
    Keep A Picture    large-toast
    VoiceOver Says    ${FAILED}
    # The page below isn't there for VoiceOver meanwhile.
    VoiceOver Does Not Say    Side by Side
    VoiceOver Presses    Dismiss
    Fills The Screen    A lake, 1 of 2
    VoiceOver Does Not Say    ${FAILED}
    VoiceOver Presses    Close
    VoiceOver Says    Side by Side
    The Tour Does By Itself    pictures    message 15    @{{['wait'] * 26}}    message 15    @{{['wait'] * 8}}    message 4294967288
    Sleep    8s
    Fills The Screen    A lake, 1 of 2
    VoiceOver Says    ${FAILED}
    VoiceOver Presses    Close
    VoiceOver Says    Side by Side    ${FAILED}
    Keep A Picture    large-toast-after
    VoiceOver Presses    Dismiss
    VoiceOver Does Not Say    ${FAILED}

One of several small pictures fills an iPhone's screen, and the others are a swipe away
    [Documentation]    Each says what it is and which of them, and it is the one that was pressed, also when the iPhone is turned.
    ...                Close leads back to the page.
    [Tags]    case:plasma/production/viewer-phone
    Open The Tour
    VoiceOver Goes To    Pictures
    VoiceOver Presses    A lake
    Fills The Screen    A lake, 1 of 2
    VoiceOver Does Not Say    Side by Side
    Keep A Picture    large
    Swipe Over    A lake, 1 of 2    left
    Fills The Screen    An icon, 2 of 2
    Keep A Picture    large-next
    Swipe Over    An icon, 2 of 2    right
    Fills The Screen    A lake, 1 of 2
    VoiceOver Presses    Close
    VoiceOver Says    Side by Side
    VoiceOver Presses    An icon
    Fills The Screen    An icon, 2 of 2
    Turn The iPhone    sideways
    Fills The Screen    An icon, 2 of 2
    Keep A Picture    large-side
    Turn The iPhone    upright
    Fills The Screen    An icon, 2 of 2
    VoiceOver Presses    Close
    VoiceOver Says    Side by Side

A moving picture plays on an iPhone until it is paused, and stands still for who asked for less motion
    [Documentation]    Measured in pictures of it, one after the other. VoiceOver reads what it shows, and what its button does next.
    [Tags]    case:plasma/production/moving-phone
    Open The Tour
    VoiceOver Goes To    Pictures
    VoiceOver Says    A ball goes from side to side    Pause A ball goes from side to side
    It Moves    A ball goes from side to side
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
    VoiceOver Says    A ball goes from side to side    Play A ball goes from side to side
    It Stands Still    A ball goes from side to side
    VoiceOver Presses    Play A ball goes from side to side
    It Moves    A ball goes from side to side

A moving picture on an iPhone stays where it is when its page is drawn again
    [Documentation]    The tour's Sync draws the page again as it begins and as it ends, without anything over it.
    [Tags]    case:plasma/production/moving-phone
    Open The Tour
    # The tour's Sync, after about 17 seconds.
    The Tour Does By Itself    pictures    wait 110    message 15
    VoiceOver Presses    Pause A ball goes from side to side
    VoiceOver Says    Play A ball goes from side to side
    It Stands Still    A ball goes from side to side
    VoiceOver Does Not Say    Syncing    Synced
    Wait Until Keyword Succeeds    30s    0s    VoiceOver Says    Synced
    It Stands Where It Stood    A ball goes from side to side

Text is easy to read on an iPhone, light and dark
    [Documentation]    Measured in pictures of the screen: every text stands out from what is behind it by 4.5 to 1.
    [Tags]    case:plasma/production/contrast
    [Template]    Text Stands Out On
    FOR    ${place}    IN    Controls    Table    Form    Settings    Writing    Tabs
        ${place}    light
        ${place}    dark
    END

Text is easier still on an iPhone with more contrast asked for
    [Documentation]    The same with Increase Contrast, where every text stands out by 7 to 1.
    [Tags]    case:plasma/production/contrast
    [Template]    Text Stands Out On
    FOR    ${place}    IN    Controls    Table    Form    Settings    Writing    Tabs
        ${place}    light    more
        ${place}    dark    more
    END

The whole tour is in Arabic on an iPhone
    [Documentation]    Every page, and every name that VoiceOver says is in Arabic, Plasma's own words too, and the
    ...                app runs from right to left: choices, links and what slides sideways begin at the right.
    [Tags]    case:plasma/production/languages
    Open The Tour    Arabic
    Nothing Is Left In English    Welcome    Controls    Sections    Drawing    Waiting    Files    Writing    Form    Settings    Tabs    Table
    Runs From Right To Left    All    Left    Done
    Runs From Right To Left    Sort by    Tasks: Number, going up    Tasks: Hide Tasks, off
    Keep A Picture    arabic-table

An event is made in Arabic on an iPhone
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

A limit beside a chart has its least at the bottom in Arabic too, on an iPhone
    [Documentation]    UIKit turns a slider around where the language runs from right to left. This one stands upright, beside a
    ...                scale that goes up in every language.
    [Tags]    case:plasma/production/limits
    Open The Tour    Arabic
    VoiceOver Goes To    Drawing
    A Limit Is Dragged    At Most    9    12    12
    VoiceOver Says    At Most: 12 km
    Keep A Picture    arabic-limit

*** Keywords ***
Text Stands Out On
    [Arguments]    ${place}    ${tone}    ${contrast}=as usual
    Open The Tour At    ${place}    ${contrast}
    Text Stands Out    ${place}    ${tone}    ${contrast}
