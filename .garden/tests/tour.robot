*** Settings ***
Documentation     Plasma's use cases, proved on a Mac with the tour in examples/tour. Each test is tagged
...               case:plasma/SCENARIO/CASE for the use case in .garden/garden.toml it proves. Run it with
...               Garden's listener, from `start_run`, so Garden keeps the result, its screenshots and
...               its video against the commit it tested. Needs Blood 0.0.23 on PATH.
Library           Process
Library           OperatingSystem

*** Variables ***
${ROOT}           ${CURDIR}/../..
${TOUR}           ${ROOT}/target/tour-mac

*** Test Cases ***
Breaking one of Apple's guidelines doesn't compile
    [Documentation]    Every program in refusals/ is refused for the rule it breaks, and the control compiles.
    [Tags]    case:plasma/production/refused
    ${r}=    Run Process    sh    refusals/check.sh    cwd=${ROOT}    stderr=STDOUT
    Log    ${r.stdout}
    Should Be Equal As Integers    ${r.rc}    0
    Should Contain    ${r.stdout}    ok       control compiles
    Should Not Contain    ${r.stdout}    WRONG

Every screen of the tour keeps Plasma's rules
    [Documentation]    The tour's tests audit every screen it can draw.
    [Tags]    case:plasma/production/second-app
    ${r}=    Run Process    blood    test    examples/tour/core    cwd=${ROOT}    stderr=STDOUT
    Log    ${r.stdout}
    Should Be Equal As Integers    ${r.rc}    0
    Should Contain    ${r.stdout}    failed=0

The tour opens as a Mac window
    [Documentation]    A window with Apple's sidebar and toolbar, from one description of a screen.
    [Tags]    case:plasma/production/mac    case:plasma/production/second-app
    Build The Tour
    Start Process    ${TOUR}    alias=tour
    Sleep    3s
    Process Should Be Running    tour
    [Teardown]    Terminate Process    tour

The tour opens at each place in its sidebar
    [Documentation]    Words, controls, a table and a page in sections.
    [Tags]    case:plasma/production/second-app
    Build The Tour
    FOR    ${place}    IN    welcome    controls    table    sections
        Start Process    ${TOUR}    --show    ${place}    alias=${place}
        Sleep    2s
        Process Should Be Running    ${place}
        Terminate Process    ${place}
    END

*** Keywords ***
Build The Tour
    ${r}=    Run Process    blood    build    tour.mac.main    -o    target/tour-mac    cwd=${ROOT}    stderr=STDOUT
    Should Be Equal As Integers    ${r.rc}    0    ${r.stdout}
