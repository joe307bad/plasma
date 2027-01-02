*** Settings ***
Documentation     A page of an iPhone app shows soon, and is whole, wherever it is scrolled and whatever is typed in it. Proved
...               with long pages in bench/long, on a simulated iPhone.
Library           long.py
Suite Setup       Long Pages Are On An iPhone
Suite Teardown    The iPhone Goes

*** Test Cases ***
A long page opens sooner than with Plasma 0.0.16, and so does the page before it
    [Documentation]    The same app is built with both, and they take turns on one iPhone. The time is from when the press was
    ...                due until the page is drawn.
    [Tags]    case:plasma/production/pages-phone
    Pages Open Sooner Than Before

A long page that is scrolled as soon as it opened has no empty lines
    [Documentation]    By a little, far, and to its end. Back shows the page before where it was left.
    [Tags]    case:plasma/production/pages-phone
    A Page That Is Scrolled At Once Is Whole

A long text on one card opens sooner than with Plasma 0.0.16, and so does the page before it
    [Documentation]    Its words wait until they are nearly in sight, as the lines of a table do.
    [Tags]    case:plasma/production/pages-phone
    Pages Open Sooner Than Before    text

A long text that is scrolled as soon as it opened is whole, to its last words
    [Tags]    case:plasma/production/pages-phone
    A Long Text Is Whole Wherever It Is Scrolled

A card with many lines above a list shows all of them
    [Tags]    case:plasma/production/pages-phone
    A Card Above A List Is Whole

The title of a card above a list is whole, at every text size and from the right
    [Tags]    case:plasma/production/title-above-list    AC-1
    Its Title Is Whole At Every Size And From The Right

On pages without a list, everything stands where it did with Plasma 0.0.16
    [Tags]    case:plasma/production/title-above-list    AC-2
    A Page Without A List Is Drawn As Before

A page with something to type in ends where the keyboard begins
    [Documentation]    One without fills the screen.
    [Tags]    case:plasma/production/pages-phone
    What Is Typed Stays Above The Keyboard

Somebody types on in a field above a list while the page is drawn again
    [Documentation]    The keyboard, the words and the cursor stay, as on a page without a list.
    [Tags]    case:plasma/production/filter
    Typing Goes On Above A List

UIKit takes each page to appear once
    [Documentation]    A page is laid out before UIKit shows it. If that counts as appearing, UIKit says that its calls are
    ...                unbalanced.
    [Tags]    case:plasma/production/pages-phone
    Each Page Appears Once To UIKit
