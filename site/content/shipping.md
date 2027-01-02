---
title: Shipping an app
description: Mac and iPhone bundles, the sandbox, signing in the cloud, TestFlight, and a notarized download for a release.
---

The scripts on this page live in Plasma's repository, not in its packages. Check out the same tag your `package.lock` uses, beside your build:

```sh
git clone --depth 1 --branch v0.0.13 https://github.com/joe307bad/plasma.git plasma
```

They find their own files from where they are, and build your packages from the folder you run them in.

## The Mac bundle

```sh
sh plasma/mac/bundle.sh PROGRAM NAME IDENTIFIER VERSION BUILD FOLDER OUT_DIR ICON.png [FILE...]
```

| Argument | Meaning |
|---|---|
| `PROGRAM` | The program `blood build` made |
| `NAME` | The app's name, such as `Plasma Tour` |
| `IDENTIFIER` | Its bundle identifier, such as `com.example.tour` |
| `VERSION`, `BUILD` | Its version and build number |
| `FOLDER` | The one folder in the person's home that it may use, such as `.myapp`, or `-` for none |
| `OUT_DIR` | Where the `.app` is written |
| `ICON.png` | A square picture, made into the app's icon |
| `FILE...` | Other files to put in the app's resources |

The app is sandboxed, as TestFlight requires. `FOLDER` is the exception the sandbox allows; internal testing accepts it, but App Store review may not. For the store give `-`, and keep the app's files under `Library/Application Support` in its home, which is then its own container. The bundle also registers a URL scheme, the last part of the identifier.

Two values in the environment change it further:

| Variable | Does |
|---|---|
| `PLASMA_CATEGORY` | The app's category, such as `public.app-category.utilities`. Developer tools if left out |
| `PLASMA_OFFLINE=1` | Leaves out the right to use the network, for an app that has no need of it |

## The iPhone bundle

```sh
sh plasma/phone/bundle.sh PACKAGE ENTRY NAME IDENTIFIER VERSION BUILD (sim|device) OUT_DIR ICON.png [FILE...]
```

`sim` builds for the simulator and `device` for a phone. The icon may not have an alpha channel.

## Uploading to TestFlight

`tools/testflight.sh` signs a build with the team's cloud-managed certificate and uploads it:

```sh
ASC_KEY_FILE=AuthKey.p8 ASC_KEY_ID=... ASC_ISSUER_ID=... APPLE_TEAM_ID=... \
  sh plasma/tools/testflight.sh build/MyApp.app com.example.myapp
```

No certificate lives on the machine: Apple signs in the cloud, so the same command works on a CI runner.

Such a build is for your team's own testers, and can't be sent to the App Store. With `PLASMA_STORE=1` it can:

```sh
PLASMA_STORE=1 ASC_KEY_FILE=... sh plasma/tools/testflight.sh build/MyApp.app com.example.myapp
```

## An example, ready for the store

[Sparebook](https://github.com/joe307bad/plasma/tree/main/examples/sparebook) is a small finished app built with Plasma. Its [`store`](https://github.com/joe307bad/plasma/tree/main/examples/sparebook/store) folder has what App Store Connect asks for, its texts, answers and screenshots, and a list of every step. It hasn't been through review yet.

## Set it up once

1. In App Store Connect, create an app record. For one app on both systems, give it **both the iOS and macOS platforms**.
2. Create an App Store Connect API key. Cloud signing most likely needs the **Admin** role.
3. Keep four values as secrets in your CI:

| Secret | Is |
|---|---|
| `APPLE_TEAM_ID` | the team's ID |
| `ASC_KEY_ID` | the key's ID |
| `ASC_ISSUER_ID` | the issuer's ID, shown above the list of keys |
| `ASC_KEY_P8` | the contents of the key file |

```sh
gh secret set ASC_KEY_P8 < ~/Downloads/AuthKey_XXXXXXXXXX.p8
```

## A Mac app to download

Given an `OUT_DIR`, `testflight.sh` signs the Mac app with a Developer ID instead, for people to download. `mac/release.sh APP IDENTIFIER ZIP NOTES` goes on to have it notarized by Apple and makes the zip. If the key isn't allowed to notarize, the app is signed only for itself, and the notes tell people how to open it from System Settings.

## From your own Mac

Garden, the first app built with Plasma, is released from a Mac on somebody's desk, with one script that uploads both of its apps and makes the download. It needs Xcode with iOS and the signing key, and no CI.
