*** Settings ***
Documentation     Plasma's use cases, proved on a Mac with the tour in examples/tour. Each test is tagged
...               case:plasma/SCENARIO/CASE for the use case in .garden/garden.toml it proves. Run it with
...               Garden's listener, from `start_run`, so Garden keeps the result, its screenshots and
...               its video against the commit it tested. Needs Blood 0.0.23 on PATH.
Library           Process
Library           OperatingSystem
# The tour's windows open behind all others and never take the keyboard: somebody may be working here.
Suite Setup       Set Environment Variable    PLASMA_BEHIND    1

*** Variables ***
${ROOT}           ${CURDIR}/../..
${TOUR}           ${ROOT}/target/tour-mac
${PHONE_APP}      ${ROOT}/target/phone/Plasma Tour.app
${PHONE_ID}       com.joebad.plasmatour
${SHOTS}          ${ROOT}/target/shots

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

The tour opens at each place in its sidebar, and at Settings
    [Documentation]    Words, controls, a table, a page in sections, and the Settings view.
    [Tags]    case:plasma/production/second-app
    Build The Tour
    FOR    ${place}    IN    welcome    controls    table    sections    settings    list    pictures    drawing    waiting
        Start Process    ${TOUR}    --show    ${place}    alias=${place}
        Sleep    2s
        Process Should Be Running    ${place}
        Terminate Process    ${place}
    END

A list item that wraps in markdown stays one item
    [Documentation]    Plasma's tests check what wrapped items, blank lines, headings and paragraphs become. Then
    ...                the tour's Welcome, whose third item is written over two lines, shows it as one.
    [Tags]    case:plasma/production/markdown
    ${r}=    Run Process    blood    test    core    cwd=${ROOT}    stderr=STDOUT
    Log    ${r.stdout}
    Should Be Equal As Integers    ${r.rc}    0
    Should Contain    ${r.stdout}    failed=0
    Build The Tour
    Start Process    ${TOUR}    --show    welcome    alias=markdown
    Sleep    3s
    Process Should Be Running    markdown
    [Teardown]    Terminate Process    markdown

The tour runs on an iPhone, and its layout keeps the guidelines at every text size
    [Documentation]    The same screens drawn by UIKit in an iOS 26 simulator. Each place is photographed
    ...                into target/shots, and every screen is audited at the smallest, usual and largest
    ...                text for clipped text, small controls and missing VoiceOver names. Needs Xcode 26 or later.
    [Tags]    case:plasma/production/phone    case:plasma/production/second-app    case:plasma/production/markdown
    ...    case:plasma/production/lists    case:plasma/production/images    case:plasma/production/custom    case:plasma/production/waiting
    ${sdk}=    Run Process    xcrun    --sdk    iphonesimulator    --show-sdk-version    stderr=STDOUT
    Skip If    ${sdk.rc} != 0 or int($sdk.stdout.strip().split('.')[0]) < 26    needs Xcode 26 or later, with its iOS SDK
    ${r}=    Run Process    sh    phone/bundle.sh    tour.phone    tour_main    Plasma Tour    ${PHONE_ID}    1.0    1    sim    target/phone    examples/tour/icon.png
    ...    examples/tour/pictures/lake.jpg    examples/tour/icon.png
    ...    cwd=${ROOT}    stderr=STDOUT
    Log    ${r.stdout}
    Should Be Equal As Integers    ${r.rc}    0    the iPhone tour didn't build
    ${r}=    Run Process    sh    phone/photograph.sh    ${PHONE_APP}    ${PHONE_ID}    ${SHOTS}
    ...    tour-iphone-welcome\=    tour-iphone-markdown\=welcome    tour-iphone-controls\=controls    tour-iphone-table\=table    tour-iphone-sections\=sections    tour-iphone-settings\=settings
    ...    tour-iphone-list\=list    tour-iphone-search\=list?silver alpine    tour-iphone-pictures\=pictures    tour-iphone-drawing\=drawing    tour-iphone-waiting\=working
    ...    cwd=${ROOT}    stderr=STDOUT    timeout=900s
    Log    ${r.stdout}
    Should Be Equal As Integers    ${r.rc}    0    the iPhone layout breaks a guideline
    FOR    ${name}    IN    welcome    markdown    controls    table    sections    settings    list    search    pictures    drawing    waiting
        File Should Exist    ${SHOTS}/tour-iphone-${name}.png
        Log    <img src="${SHOTS}/tour-iphone-${name}.png" width="300">    html=yes
    END

*** Keywords ***
Build The Tour
    ${r}=    Run Process    blood    build    tour.mac.main    -o    target/tour-mac    cwd=${ROOT}    stderr=STDOUT
    Should Be Equal As Integers    ${r.rc}    0    ${r.stdout}
