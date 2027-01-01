# Sending Sparebook to the App Store

Everything here is ready, and nothing was sent. What follows needs Joe's Apple account. An hour or so of answering and pasting; then Apple reviews it.

| File | For |
|---|---|
| `listing.toml` | The texts and answers to paste |
| `pictures/` | Screenshots in sizes that Apple takes: `iphone-*` (1206 × 2622), `ipad-*` (2064 × 2752), `mac-*` (2880 × 1800) |
| `pictures.sh` | Makes them again. The Mac's are dark, as the Mac they were made on was: for light ones, run it again in Light Mode |
| `../icon.png` | The icon, 1024 × 1024. The apps have it in them already |

## Before

- [ ] Merge the pull request and put the site online, so that <https://plasma.joebad.com/sparebook/> is there. Review opens it.
- [ ] Look up "Sparebook" in the trademark registers that matter to you. A web search found no app or brand of that name, but that isn't a search of a register.
- [ ] Let `python3 .garden/tests/day.py check` say `day: ok`.

## In App Store Connect

- [ ] Agreements: the one for free apps is accepted, with nothing waiting to be signed.
- [ ] Register the identifier `com.joebad.sparebook` for iOS and macOS.
- [ ] New app: both the iOS and the macOS platform, the name Sparebook, English, that identifier, and any SKU, such as `sparebook`. If the name is taken, try "Sparebook: Filters & Bulbs", and change `listing.toml`.
- [ ] Paste the texts, for iOS and for macOS. Category, age rating and App Privacy are in `listing.toml`.
- [ ] For the European Union, say whether you are a trader. That is your own declaration, and it decides what Apple shows about you.
- [ ] Add the pictures.
- [ ] Under App Review Information, give your own name, telephone number and email. They aren't in this repository on purpose.

## The builds

```sh
blood build sparebook.mac.main -o target/sparebook-mac
PLASMA_OFFLINE=1 PLASMA_CATEGORY=public.app-category.utilities \
  sh mac/bundle.sh target/sparebook-mac Sparebook com.joebad.sparebook 1.0 1 - target/store/mac examples/sparebook/icon.png
sh phone/bundle.sh sparebook.phone sparebook_main Sparebook com.joebad.sparebook 1.0 1 device target/store/phone examples/sparebook/icon.png
```

Then, with the four `ASC_` and `APPLE_` values that [Shipping an app](https://plasma.joebad.com/shipping/) explains, upload both. `PLASMA_STORE=1` is what makes them builds that can go to the store, and not only to your own testers:

```sh
PLASMA_STORE=1 sh tools/testflight.sh target/store/mac/Sparebook.app com.joebad.sparebook
PLASMA_STORE=1 sh tools/testflight.sh target/store/phone/Sparebook.app com.joebad.sparebook
```

- [ ] Try both from TestFlight, on a real iPhone. Everything until now ran on a Mac and in a simulator: add a thing, give it a photo from Photos, close the app and open it again.
- [ ] Choose the builds, and press Add for Review and Submit.

Each later upload needs a higher build number than `1`.

## What review may say

- **4.2, too little of an app.** It has a book, due days, a shopping list, photos and a history, and works by itself. If they ask, say what it does that a list of reminders doesn't: it knows what to buy.
- **4.3, like other apps.** There are apps about looking after a home. This one is about what each thing takes.
- **The link to a page under plasma.joebad.com.** It is the help and privacy page of this app, and nothing is sold there.
