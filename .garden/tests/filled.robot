*** Settings ***
Documentation     A page whose editor is as large as there is room for, with a line of buttons that stays below it: the tour's Tabs.
Library           filled.py
Suite Setup       The Tour Is Ready On A Mac
Suite Teardown    Close Everything
Test Teardown     Close The Tour
Test Tags         case:plasma/production/filled

*** Test Cases ***
On a Mac an editor fills its page, and follows the window
    [Documentation]    The same window, made larger and smaller: the editor gets what the window gets.
    [Tags]    AC-1    AC-2
    The Editor Follows The Window    980x660    1300x900    820x560    980x660

On a Mac a long text leaves the buttons in sight
    [Tags]    AC-2
    A Long Text Leaves The Button In Sight

In a low window the page scrolls, and nothing is cut off
    [Tags]    AC-4
    A Low Window Scrolls    720x280

On a Mac what was typed stays over another tab
    [Documentation]    Through what VoiceOver finds, which also says which tab is chosen.
    [Tags]    AC-5    AC-6
    What Was Typed Stays Over Another Tab    A thought that nobody saved

The tabs are used with the keyboard alone
    [Tags]    AC-6
    The Tabs Are Used With The Keyboard

An ordinary editor is as high as before
    [Tags]    AC-7
    An Ordinary Editor Is As High In Every Window    400    980x660    1300x900

On a Mac a button waits for the first change in the editor
    [Tags]    AC-8
    Start Over Waits For The First Key
    Its Menu Item Waits With It

The same editor on two pages is as high as each of them asks
    [Tags]    AC-1    AC-7
    Each Page Gives The Editor Its Own Height

On a Mac a toast leaves the buttons below the editor free
    [Tags]    AC-2
    A Toast Leaves The Buttons Free
