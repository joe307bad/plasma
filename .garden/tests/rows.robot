*** Settings ***
Documentation     Which row a click is for, and what somebody works on, are easy to see. Nothing takes the pointer: the app is given
...               the event it would get.
Library           rows.py
Library           OperatingSystem
Library           Process
Suite Setup       The Tour Is Built
Suite Teardown    Terminate All Processes    kill=True
Test Tags         case:plasma/production/rows

*** Variables ***
${ROOT}           ${CURDIR}/../..

*** Test Cases ***
On a Mac, the row under the pointer has a faint background in every kind of list
    [Documentation]    The whole row, and nothing but it. What is in the row stays where it was.
    [Tags]    AC-1    AC-4
    FOR    ${kind}    IN    a table    a list    the sidebar    a list of sections    a heading that folds
        The Row Under The Pointer Is Lit    ${kind}
    END
    It Goes Out When The Pointer Leaves

Rows that do nothing, and a chosen one, stay as they are under the pointer
    [Tags]    AC-2    AC-3
    Nothing Is Lit At    table    600    290    a line of column names
    Nothing Is Lit At    table    400    503    words below a table
    Nothing Is Lit At    table    100    142    the chosen place
    Nothing Is Lit At    sections    300    146    the open section

One row at most is lit, where the pointer is, when the page moves or is drawn again
    [Tags]    AC-5
    It Follows    the-page-moved
    It Follows    the-page-drawn-again
    A Long List That Scrolls Takes No Lit Row Along

A lit row can be seen and read in light, dark and high contrast, and is fainter than a chosen one
    [Tags]    AC-3    AC-6
    A Lit Row Is Fainter Than A Chosen One    light
    A Lit Row Is Fainter Than A Chosen One    dark
    A Lit Row Is Fainter Than A Chosen One    light    more
    A Lit Row Is Fainter Than A Chosen One    dark    more

On a Mac, the line around a dot is 2.5 points wide, in the dot's colour, and touches nothing
    [Tags]    AC-8    AC-9    AC-10
    The Line Around A Dot Has Its Colour
    The Line Goes With Its Dot When The Mac Turns Dark

A list of 10,000 rows scrolls as smoothly with the pointer over it
    [Tags]    AC-7
    A Long List Scrolls Smoothly Under The Pointer

On an iPhone, the line around a dot is as wide, in the dot's colour, and touches nothing
    [Tags]    AC-8    AC-9    AC-10
    The Line Around A Dot Has Its Colour On An iPhone

With Reduce Motion, the line around a dot is whole and stands still
    [Tags]    AC-11
    The Line Around A Dot Has Its Colour    still=${True}

*** Keywords ***
The Tour Is Built
    Set Environment Variable    PLASMA_BEHIND    1
    ${r}=    Run Process    blood    build    tour.mac.main    -o    target/tour-mac    cwd=${ROOT}    stderr=STDOUT
    Should Be Equal As Integers    ${r.rc}    0    ${r.stdout}
