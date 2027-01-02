*** Settings ***
Documentation     Part of a Mac's screen is recorded, with the tour's Files page. Nobody's screen or pointer is taken, and macOS
...               asks nobody: film.m stands in for the pointer, and for the pictures that ScreenCaptureKit would give.
Library           record.py
Suite Setup       The Tour Can Record
Suite Teardown    No Recording Stays
Test Teardown     Apps That Record Close

*** Test Cases ***
Part of the screen is dragged over, recorded, and stopped with a button over everything
    [Documentation]    Just that part, without sound and without the app's own marks, as a video that plays.
    [Tags]    case:plasma/production/record-mac    AC-1
    A Part Is Recorded

What stands still is as long in the video as it was on the screen
    [Tags]    case:plasma/production/record-mac    AC-1
    A Still Screen Is Recorded In Full

Escape, or a click without a drag, records nothing
    [Tags]    case:plasma/production/record-mac    AC-2
    Thinking Better Of It Records Nothing    escape
    Thinking Better Of It Records Nothing    300 300 0 0

An app that may not record the screen says so, and leads to System Settings
    [Tags]    case:plasma/production/record-mac    AC-3
    Leave Is Missing

A recording that can't begin, or breaks off, says why, and what there is stays
    [Tags]    case:plasma/production/record-mac    AC-3
    What Goes Wrong Is Said

A recording ends by itself before it is too big
    [Tags]    case:plasma/production/record-mac    AC-4
    A Big Recording Ends In Time

An app that is hidden goes on recording, and its Stop button stays
    [Tags]    case:plasma/production/record-mac    AC-5
    Hiding The App Changes Nothing

An app that closes or is killed while it records leaves a video that plays
    [Tags]    case:plasma/production/record-mac    AC-5
    The End Of The App Loses Little
