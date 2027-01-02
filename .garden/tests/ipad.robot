*** Settings ***
Documentation     The tour on an iPad: the iPhone's app, with a sidebar. Needs Blood 0.0.23 on PATH, and Xcode 26 or later.
Library           Process
Library           OperatingSystem

*** Variables ***
${ROOT}           ${CURDIR}/../..
${OUT}            target/pad
${APP}            ${ROOT}/${OUT}/Plasma Tour.app
${ID}             com.joebad.plasmatour
${SHOTS}          ${ROOT}/target/shots/ipad

*** Test Cases ***
The tour fills an iPad, with its places in a sidebar
    [Documentation]    The app's window is as big as the iPad's screen, with the sidebar beside the page. Each place is
    ...                opened as a tap on the sidebar does. Every screen is audited at the smallest, usual and largest
    ...                text for clipped text, small controls, missing VoiceOver names, and a sidebar that doesn't show
    ...                which place is open.
    [Tags]    case:plasma/production/ipad
    ${sdk}=    Run Process    xcrun    --sdk    iphonesimulator    --show-sdk-version    stderr=STDOUT
    Skip If    ${sdk.rc} != 0 or int($sdk.stdout.strip().split('.')[0]) < 26    needs Xcode 26 or later, with its iOS SDK
    ${r}=    Run Process    sh    phone/bundle.sh    tour.phone    tour_main    Plasma Tour    ${ID}    1.0    1    sim    ${OUT}    examples/tour/icon.png
    ...    examples/tour/pictures/lake.jpg    examples/tour/pictures/moves.gif    examples/tour/icon.png
    ...    cwd=${ROOT}    stderr=STDOUT
    Log    ${r.stdout}
    Should Be Equal As Integers    ${r.rc}    0    the iPad tour didn't build
    # The simulator adds to a log that is there, and an older run's results would count.
    Remove Directory    ${SHOTS}    recursive=yes
    ${r}=    Run Process    sh    phone/photograph.sh    ${APP}    ${ID}    ${SHOTS}
    ...    tour-ipad-welcome\=    tour-ipad-controls\=controls    tour-ipad-table\=table    tour-ipad-sections\=sections    tour-ipad-settings\=settings    tour-ipad-toast\=sync-failed
    ...    tour-ipad-list\=list    tour-ipad-search\=list?silver alpine    tour-ipad-pictures\=pictures    tour-ipad-drawing\=drawing    tour-ipad-waiting\=working    tour-ipad-files\=files
    ...    cwd=${ROOT}    env:DEVICE=ipad    stderr=STDOUT    timeout=900s
    Log    ${r.stdout}
    Should Be Equal As Integers    ${r.rc}    0    the iPad layout breaks a guideline: ${r.stdout}[-1500:]    values=False
    # An iPad Pro has two pixels to a point.
    ${size}=    Run Process    sips -g pixelWidth -g pixelHeight tour-ipad-welcome.png | awk '/pixel/{print $2 / 2}'    shell=True    cwd=${SHOTS}
    ${width}    ${height}=    Evaluate    $size.stdout.split()
    FOR    ${text}    IN    extra-small    large    accessibility-extra-extra-extra-large
        Should Match Regexp    ${r.stdout}    (?m)^${text}: the window is ${width} by ${height} points, its sidebar [1-9][0-9]+$
        Should Contain    ${r.stdout}    ${text}: finished, 16 screens, 0 problems
    END
    FOR    ${name}    IN    welcome    controls    table    sections    settings    toast    list    search    pictures    drawing    waiting    files
        File Should Exist    ${SHOTS}/tour-ipad-${name}.png
        Log    <img src="${SHOTS}/tour-ipad-${name}.png" width="500">    html=yes
    END
