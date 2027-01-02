*** Settings ***
Documentation     The same page on an iPhone: what is below the editor stays above the keyboard.
Library           filled.py
Suite Setup       The Tour Is Ready On An iPhone
Suite Teardown    Close Everything
Test Teardown     Close The Tour
Test Tags         case:plasma/production/filled

*** Test Cases ***
On an iPhone an editor ends above the tab bar, and above the keyboard while somebody types
    [Tags]    AC-2    AC-3
    It Ends Above The Keyboard

On an iPhone a long text leaves the buttons in sight
    [Tags]    AC-2    AC-3
    A Long Text Leaves The Button In Sight

On an iPhone on its side nothing is cut off
    [Tags]    AC-4
    A Low Screen Scrolls

On an iPhone what was typed stays over another tab
    [Tags]    AC-5    AC-6
    What Was Typed Stays Over Another Tab    A thought that nobody saved

On an iPhone a button waits for the first change in the editor
    [Tags]    AC-8
    Start Over Waits For The First Key

On an iPhone a toast leaves the buttons below the editor free
    [Tags]    AC-2
    A Toast Leaves The Buttons Free

On an iPhone with the largest text the page comes to rest, and its buttons are below each other
    [Tags]    AC-9
    The Largest Text Fits    accessibility-extra-extra-extra-large
    The Largest Text Fits    extra-extra-extra-large
