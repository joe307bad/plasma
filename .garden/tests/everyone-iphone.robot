*** Settings ***
Documentation     The tour on an iPhone as people use it who can't see it, can't see it well, or read another language. VoiceOver's
...               own tree of elements is read, tapped and typed in through XCUITest, in a simulator.
Library           everyone.py
Suite Setup       The Tour Is Ready On An iPhone
Suite Teardown    Close Everything
Test Teardown     Close The Tour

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

Fields say what they are to VoiceOver on an iPhone
    [Tags]    case:plasma/production/fields
    Open The Tour
    VoiceOver Goes To    Form
    Fields Say What They Are    Title    Place    Notes
    VoiceOver Presses    Add Guest
    Fields Say What They Are    Name    Email
    Keep A Picture    fields

Text is easy to read on an iPhone, light and dark
    [Documentation]    Measured in pictures of the screen: every text stands out from what is behind it by 4.5 to 1.
    [Tags]    case:plasma/production/contrast
    [Template]    Text Stands Out On
    FOR    ${place}    IN    Controls    Table    Form    Settings    Writing
        ${place}    light
        ${place}    dark
    END

Text is easier still on an iPhone with more contrast asked for
    [Documentation]    The same with Increase Contrast, where every text stands out by 7 to 1.
    [Tags]    case:plasma/production/contrast
    [Template]    Text Stands Out On
    FOR    ${place}    IN    Controls    Table    Form    Settings    Writing
        ${place}    light    more
        ${place}    dark    more
    END

The whole tour is in Arabic on an iPhone
    [Documentation]    Every page, and every name that VoiceOver says is in Arabic, Plasma's own words too, and the
    ...                app runs from right to left: choices, links and what slides sideways begin at the right.
    [Tags]    case:plasma/production/languages
    Open The Tour    Arabic
    Nothing Is Left In English    Welcome    Controls    Sections    Drawing    Waiting    Files    Writing    Form    Settings    Table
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

*** Keywords ***
Text Stands Out On
    [Arguments]    ${place}    ${tone}    ${contrast}=as usual
    Open The Tour At    ${place}    ${contrast}
    Text Stands Out    ${place}    ${tone}    ${contrast}
