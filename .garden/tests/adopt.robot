*** Settings ***
Documentation     Another project can adopt Plasma: fetch it as a package, read the docs, and build a first
...               app from them. Needs Blood 0.0.23 on PATH, the network, and Google Chrome to photograph the docs.
Library           Process
Library           OperatingSystem
# Windows open behind all others and never take the keyboard: somebody may be working here.
Suite Setup       Set Environment Variable    PLASMA_BEHIND    1

*** Variables ***
${ROOT}           ${CURDIR}/../..
${SITE}           https://plasma.joebad.com
${GARDEN_LOCK}    https://raw.githubusercontent.com/joe307bad/blood/main/package.lock
${CHROME}         /Applications/Google Chrome.app/Contents/MacOS/Google Chrome
${SHOTS}          ${ROOT}/target/shots
${NEW}            ${ROOT}/target/newcomer

*** Test Cases ***
Another project fetches Plasma, with its licence, and opens a window with it
    [Documentation]    An app outside this workspace depends on this very commit, and the MIT licence comes with
    ...                each package. The version the docs tell people to use is released, and Garden uses a released one.
    [Tags]    case:plasma/production/package
    ${r}=    Run Process    sh    tools/fetched.sh    HEAD    target/fetched    cwd=${ROOT}    stderr=STDOUT    timeout=300s
    Log    ${r.stdout}
    Should Be Equal As Integers    ${r.rc}    0    ${r.stdout}
    ${licence}=    Get File    ${ROOT}/core/LICENSE
    Should Start With    ${licence}    MIT License
    ${named}=    Run Process    grep -rhoE 'plasma.git", tag: "v[0-9.]+"|--branch v[0-9.]+' README.md site/content | grep -oE 'v[0-9.]+$|v[0-9.]+"$' | tr -d '"' | sort -u
    ...    shell=True    cwd=${ROOT}
    Should Match Regexp    ${named.stdout}    ^v\\d+\\.\\d+\\.\\d+$    the docs should all name one version: ${named.stdout}
    ${tags}=    Run Process    git    ls-remote    --exit-code    --tags    https://github.com/joe307bad/plasma.git    refs/tags/${named.stdout}
    Should Be Equal As Integers    ${tags.rc}    0    ${named.stdout}, which the docs name, isn't released
    ${lock}=    Run Process    curl    -fsS    --retry    2    ${GARDEN_LOCK}    stderr=STDOUT
    Should Be Equal As Integers    ${lock.rc}    0    ${lock.stdout}
    Should Match Regexp    ${lock.stdout}    name: "plasma"\\s+url: "https://github.com/joe307bad/plasma.git"\\s+version: "[^"]+"\\s+ref: "refs/tags/v
    Open And Look    ${ROOT}/target/fetched    fetched
    [Teardown]    Terminate All Processes

The docs are live, and every link in them leads somewhere
    [Documentation]    Every page the site's map lists is served, and so is all they link to on the site.
    [Tags]    case:plasma/production/docs
    ${r}=    Run Process    python3    -I    ${CURDIR}/live.py    ${SITE}    stderr=STDOUT    timeout=120s
    Log    ${r.stdout}
    Should Be Equal As Integers    ${r.rc}    0    ${r.stdout}
    Create Directory    ${SHOTS}
    FOR    ${name}    ${page}    IN    docs-home    /    docs-install    /install/    docs-first-app    /first-app/
        Remove File    ${SHOTS}/${name}.png
        ${r}=    Run Process    ${CHROME}    --headless    --disable-gpu    --hide-scrollbars    --window-size\=1280,900
        ...    --user-data-dir\=${ROOT}/target/chrome    --screenshot\=${SHOTS}/${name}.png    ${SITE}${page}    stderr=STDOUT    timeout=45s    on_timeout=terminate
        File Should Exist    ${SHOTS}/${name}.png    ${r.stdout}
        Log    <img src="${SHOTS}/${name}.png" width="600">    html=yes
    END

Somebody new builds a first app from the docs alone
    [Documentation]    Your first app, followed to the letter in an empty folder with nothing fetched before: each
    ...                block of code goes in the file the page names, and each command runs as written. The app opens
    ...                a window as the page first has it, counts when Add One is pressed, and has a sidebar at the end.
    [Tags]    case:plasma/production/newcomer
    Remove Directory    ${NEW}    recursive=True
    ${r}=    Run Process    python3    -I    ${CURDIR}/follow.py    ${ROOT}/site/content/first-app.md    ${NEW}
    ...    env:XDG_CACHE_HOME=${NEW}/cache    stderr=STDOUT    timeout=300s
    Log    ${r.stdout}
    Should Be Equal As Integers    ${r.rc}    0    ${r.stdout}
    Open And Look    ${NEW}/counter-1    first
    Set Environment Variable    PLASMA_PRESS    1
    Open And Look    ${NEW}/counter-2    sidebar
    [Teardown]    Run Keywords    Remove Environment Variable    PLASMA_PRESS    AND    Terminate All Processes

*** Keywords ***
Open And Look
    [Documentation]    Opens an app for long enough to be seen and recorded, and sees that it stays open.
    [Arguments]    ${program}    ${alias}
    Start Process    ${program}    alias=${alias}    stderr=STDOUT
    Sleep    5s
    Process Should Be Running    ${alias}
    Terminate Process    ${alias}
