# Mistletoe Movie Bingo for iPhone and iPad

The native SwiftUI version of the bingo card in `../index.html`. Fully offline, no accounts, no tracking.

## Run it

You need a Mac with Xcode 16 or later.

1. Open `MovieBingo.xcodeproj`.
2. Pick an iPhone simulator, or your own iPhone or iPad, and press Run.
   For a real device, choose your Apple ID team under the MovieBingo target's
   **Signing & Capabilities** tab if Xcode asks (a free Apple ID works for personal installs).

Run the tests with ⌘U, or from Terminal:

```
xcodebuild test -project MovieBingo.xcodeproj -scheme MovieBingo \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

## Features

- **Solo or Duo.** Duo gives two people on one device their own cards for the same movie.
  On iPhone, tap a player's score to switch cards; on iPad both cards sit side by side.
  Tap the pencil to rename a player. The first bingo names the winner.
- **Light, Dark or Match iPhone**, from the button at the top right. The app icon has light,
  dark and tinted versions for iOS 18 home screens.
- Card numbers, Classic and Deep cuts styles, the movie title, saved progress, haptics,
  Keep screen on, and sharing your card number.

## What's inside

| File | What it does |
| --- | --- |
| `Squares.swift` | All 146 squares, in the same order as the web version |
| `BingoEngine.swift` | Dealing cards, wins, and the saved game. No UI code |
| `GameStore.swift` | Applies taps for one or two players and saves after every change |
| `Appearance.swift` | The Light / Dark / Match iPhone setting |
| `ContentView.swift`, `BingoGridView.swift`, `Effects.swift` | The screens, snowfall and the Bingo! card |

Card numbers deal the same card in the app and on the web page, so friends can mix
phones and browsers. The tests check this against values computed from the web code.
If you add or reorder squares, change both `Squares.swift` and `bingo.html` the same way,
then update the expected cards in the tests.

The app icon is drawn in `icon-source.html`. To change it, edit that file, then screenshot it at
1024×1024 with `#light`, `#dark` and `#tinted` after the file name, and save the three PNGs into
`MovieBingo/Assets.xcassets/AppIcon.appiconset`.
