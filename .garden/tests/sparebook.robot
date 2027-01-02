*** Settings ***
Documentation     Sparebook, a second app built with Plasma: what somebody does with it on a Mac and an iPhone, a whole day of it,
...               and what App Store review asks for. Nothing takes the screen, and nobody's book is touched.
Library           sparebook.py
Library           Process
Suite Setup       Sparebook Is Built For A Mac
Suite Teardown    Nothing That Was Made Stays

*** Variables ***
${ROOT}           ${CURDIR}/../..
${PHONE}          ${False}

*** Test Cases ***
Sparebook's own tests pass, and every screen keeps Plasma's rules
    [Tags]    case:plasma/production/second-app
    ${r}=    Run Process    blood    test    examples/sparebook/core    cwd=${ROOT}    stderr=STDOUT
    Log    ${r.stdout}
    Should Be Equal As Integers    ${r.rc}    0
    Should Contain    ${r.stdout}    failed=0

On a Mac a thing is written down, bought for and changed, and is there again the next time
    [Documentation]    With a photo of its label. Each step opens the app anew, and reads its window.
    [Tags]    case:plasma/production/second-app    case:plasma/production/mac
    A Mac Keeps What Is Written Down

A book that can't be read is set aside, and the app says where
    [Tags]    case:plasma/production/second-app
    A Mac Sets Aside A Book It Can Not Read

Today is the day where the device is
    [Documentation]    On two islands that are 25 hours apart, so that they never have the same day.
    [Tags]    case:plasma/production/second-app
    A Mac Knows The Day Where It Is
    The iPhone Is There
    An iPhone Knows The Day Where It Is

On an iPhone a thing is written down, and is there again the next time
    [Tags]    case:plasma/production/second-app    case:plasma/production/phone
    The iPhone Is There
    An iPhone Keeps What Is Written Down

On an iPhone a page that is open under another tab follows
    [Documentation]    It is changed from Shopping, and erased from Settings, while its page is open in Things.
    [Tags]    case:plasma/production/second-app    case:plasma/production/phone
    The iPhone Is There
    An iPhone Page Follows What Is Done In Another Tab

On an iPhone a photo goes to the thing it was taken for
    [Documentation]    Also when it comes late, and another thing is being edited by then.
    [Tags]    case:plasma/production/second-app
    The iPhone Is There
    An iPhone Photo Goes To Its Own Thing

Sparebook's layout keeps the guidelines on an iPhone at every text size
    [Tags]    case:plasma/production/second-app    case:plasma/production/phone
    Every Screen Keeps The Guidelines On    iphone

Sparebook's layout keeps the guidelines on an iPad at every text size
    [Tags]    case:plasma/production/second-app
    Every Screen Keeps The Guidelines On    ipad

Sparebook runs for a whole day without crashing
    [Documentation]    It was begun a day before, with day.py, and this only reads how it went: it fails until 24 hours are
    ...                over, if the app ended or crashed, and if the app at this commit isn't the one that ran.
    [Tags]    case:plasma/production/day
    ${r}=    Run Process    python3    .garden/tests/day.py    check    cwd=${ROOT}    stderr=STDOUT
    Log    ${r.stdout}
    Should Be Equal As Integers    ${r.rc}    0    ${r.stdout}[-700:]    values=False
    Should Contain    ${r.stdout}    day: ok

What App Store review asks for is there
    [Documentation]    Bundles, privacy, texts and pictures. That it passes is another use case, and stays open until it did.
    [Tags]    case:plasma/production/store-ready
    The Mac Bundle Asks For Nothing It Does Not Need
    The iPhone Bundle Is Made For A Real One
    The Texts Fit And The Page They Name Is On The Site
    The Pictures Have Sizes That Apple Takes

*** Keywords ***
The iPhone Is There
    [Documentation]    Made by the first test that needs it, for all of them.
    IF    ${PHONE}    RETURN
    Sparebook Is Built For An iPhone
    Sparebook Is On An iPhone
    Set Suite Variable    ${PHONE}    ${True}
