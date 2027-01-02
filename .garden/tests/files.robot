*** Settings ***
Documentation     Somebody gives an app files, the way the system does it, and plays videos: with the tour's Files page, on a Mac
...               and a simulated iPhone. On a Mac the test names what would be chosen in the system's panel, which would take
...               the screen. On an iPhone the system's own pickers open, and a helper in the app answers them.
Library           files.py
Suite Setup       The Tour Is On A Mac
Suite Teardown    Nothing That Was Made Stays
Test Teardown     Apps That Are Open Close

*** Test Cases ***
On a Mac, files that are chosen show on the page
    [Documentation]    One it can't show is said to be so, and the rest is taken all the same.
    [Tags]    case:plasma/production/files-mac
    A Mac Takes What Is Chosen

On a Mac, files that are dropped on the window show
    [Documentation]    Wherever the app is: it goes to the page that shows them.
    [Tags]    case:plasma/production/files-mac
    A Mac Takes What Is Dropped

On a Mac, files and copied pictures can be pasted
    [Documentation]    Also part of the screen that was copied, which is no file yet. Pasted words are left alone.
    [Tags]    case:plasma/production/files-mac
    A Mac Takes What Is Pasted

An app that is packaged may read only the files somebody picked
    [Documentation]    The sandbox has that one entitlement for files, and an iPhone app asks no leave to see photos.
    [Tags]    case:plasma/production/files-mac    case:plasma/production/files-phone
    A Packaged App Reads What Was Picked And No More
    The iPhone Is There
    An iPhone App Asks No Leave To See Photos

A video plays in the page on a Mac
    [Tags]    case:plasma/production/videos
    A Mac Plays A Video

On an iPhone, files come from Photos or from Files
    [Documentation]    It asks which, and the system's own picker opens. What is chosen there is copied for the app and shows,
    ...                also two with the same name.
    [Tags]    case:plasma/production/files-phone
    The iPhone Is There
    An iPhone Asks Where From
    An iPhone Takes What Is Picked In Photos
    An iPhone Takes What Is Picked In Files

On an iPhone, photos come in the order they were picked
    [Documentation]    The picker numbers them. The first takes longest to copy, and is still first. One that can't be copied
    ...                leaves the others as they were.
    [Tags]    case:plasma/production/files-order    AC-1    AC-2
    The iPhone Is There
    An iPhone Keeps The Order    order    Later/first.png    Second/second.png    Third/third.png
    An iPhone Keeps The Order    order-without-one    Second/second.png    Gone/never.png    Later/first.png    Third/third.png

On an iPhone, nothing changes if nothing is chosen
    [Tags]    case:plasma/production/files-phone
    The iPhone Is There
    An iPhone Stays As It Was If Nothing Is Picked

A video plays over the whole screen on an iPhone
    [Documentation]    WebM, which an iPhone can't play, says to watch it on a Mac.
    [Tags]    case:plasma/production/videos
    The iPhone Is There
    An iPhone Plays A Video

*** Keywords ***
The iPhone Is There
    [Documentation]    Made by the first test that needs it, for all of them.
    ${there}=    Get Variable Value    ${PHONE}    ${False}
    IF    not ${there}
        The Tour Is On An iPhone
        Set Suite Variable    ${PHONE}    ${True}
    END
