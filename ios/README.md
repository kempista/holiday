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

## What's inside

| File | What it does |
| --- | --- |
| `Squares.swift` | All 146 squares, in the same order as the web version |
| `BingoEngine.swift` | Dealing cards, wins, and the saved game. No UI code |
| `GameStore.swift` | Applies taps and saves after every change |
| `ContentView.swift`, `BingoGridView.swift`, `Effects.swift` | The screens, snowfall and the Bingo! card |

Card numbers deal the same card in the app and on the web page, so friends can mix
phones and browsers. The tests check this against values computed from the web code.
If you add or reorder squares, change both `Squares.swift` and `bingo.html` the same way,
then update the expected cards in the tests.
