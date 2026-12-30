---
title: Shipping an app
description: Mac and iPhone bundles, the sandbox, signing in the cloud, TestFlight, and a notarized download for a release.
---

The scripts on this page live in Plasma's repository, not in its packages. Check out the same tag your `package.lock` uses, beside your build:

```sh
git clone --depth 1 --branch v0.0.8 https://github.com/joe307bad/plasma.git plasma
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
| `FOLDER` | The one folder in the person's home that it may use, such as `.myapp` |
| `OUT_DIR` | Where the `.app` is written |
| `ICON.png` | A square picture, made into the app's icon |
| `FILE...` | Other files to put in the app's resources |

The app is sandboxed, as TestFlight requires. `FOLDER` is the exception the sandbox allows; internal testing accepts it, but App Store review may not, and a public release would need a shared app group instead. The bundle also registers a URL scheme, the last part of the identifier.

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

## In CI

Garden, the first app built with Plasma, uploads both of its apps on every merge to `main` that changes them. Its workflow builds on GitHub's macOS 26 runners and uses these scripts unchanged. A missing signing key skips the upload with a warning, so forks still pass.
