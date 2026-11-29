# Mistletoe Movie Bingo for iPhone and iPad

The native SwiftUI version of the bingo card in `../docs/index.html`. Fully offline, no accounts, no tracking.

## Run it

You need a Mac with **Xcode 27.1 or later** (the iPhone Duo layout uses the iOS 27.1 SDK). The app still runs on iOS 17 and up.

1. Open `MovieBingo.xcodeproj`.
2. Pick an iPhone simulator, or your own iPhone or iPad, and press Run.
   For a real device, choose your Apple ID team under the MovieBingo target's
   **Signing & Capabilities** tab if Xcode asks (a free Apple ID works for personal installs).

Run the tests with ⌘U, or from Terminal:

```
xcodebuild test -project MovieBingo.xcodeproj -scheme MovieBingo \
  -destination 'platform=iOS Simulator,name=iPhone Duo'
```

## Features

- **One card per phone.** Each person plays on their own iPhone (or the web page). Share your
  card number so a friend can play the same card, or everyone deals their own and races.
- **iPhone Duo.** Folded, the app is a normal one-column phone layout. Unfolded, it splits at the
  fold: controls on one half and your card on the other, so no square ever sits on the crease.
  iPad and iPhone in landscape get the same two-pane layout split down the middle.
- **Two players on this phone** (optional, under Playing with friends). Each player gets a card.
  On a phone, tap a player's score to switch cards; unfolded or on iPad, one card sits on each half.
- **Light, Dark or Match iPhone**, from the button at the top right. The app icon has light,
  dark and tinted versions.
- Small Town cards for a cozy made-for-TV Christmas romance; Big Screen cards for any holiday movie. Plus the movie title, saved progress, haptics, Keep screen on.

## What's inside

| File | What it does |
| --- | --- |
| `Squares.swift` | All 146 squares, in the same order as the web version |
| `BingoEngine.swift` | Dealing cards, wins, and the saved game. No UI code |
| `GameStore.swift` | Applies taps for one or two players and saves after every change |
| `Appearance.swift` | The Light / Dark / Match iPhone setting |
| `ContentView.swift` | The screen, including the fold-aware two-pane layout (`SplitColumns`) |
| `BingoGridView.swift`, `Effects.swift` | The card, snowfall and the Bingo! message |

Card numbers deal the same card in the app and on the web page, so friends can mix
phones and browsers. The tests check this against values computed from the web code.
If you add or reorder squares, change both `Squares.swift` and `docs/index.html` the same way,
then update the expected cards in the tests.

The app icon is drawn in `icon-source.html`. To change it, edit that file, then screenshot it at
1024×1024 with `#light`, `#dark` and `#tinted` after the file name, and save the three PNGs into
`MovieBingo/Assets.xcassets/AppIcon.appiconset`.
