# Mistletoe Movie Bingo

Bingo cards for cozy Christmas TV movies. Tap a square when it happens on screen: the big-city
career woman goes home, the family business is in trouble, the coffee cup is clearly empty.

- **Web:** [`docs/`](docs/), a single page ready for GitHub Pages. It works on phones, tablets and
  foldables, can be added to the home screen, and keeps working offline.
- **iPhone and iPad:** [`ios/`](ios/README.md), a native SwiftUI app.

Both deal the same card for the same card number, so friends can mix phones, browsers and the app.

## Publish on GitHub Pages

1. Merge this branch into `main` (or pick this branch in step 3).
2. On GitHub, open the repository's **Settings → Pages**.
3. Under **Build and deployment**, choose **Deploy from a branch**, pick `main` and the **`/docs`** folder, and save.
4. After a minute the site is live at `https://<your-username>.github.io/holiday/`.

The `index.html` at the top of the repository only forwards to `docs/`, in case Pages is set to the root folder instead.

## How to play

- Tap a square when it happens. Rows, columns and diagonals score; the center is free.
- **Small Town** cards are for a cozy made-for-TV Christmas romance. **Big Screen** cards are for any holiday movie, from Elf to Die Hard, with nods to famous films like Die Hard and Elf and some rarer moments.
- **Share my card** sends a link that opens straight to your card. Or type a friend's card number.
- **Swaps:** before you mark anything, swap up to 10 squares you don't like for new ones. During the movie, **Trade 2 for 1** gives up two marked squares to replace one open square (bingo squares, the blue miracle square and the free square can't be traded).
- **Score:** one point for every marked square. When the movie ends, tap **Movie's over**: a bingo wins, and if nobody has one, the most squares marked wins. Share your score to compare with friends on their own phones.
- **Christmas Miracle:** every card hides one miracle square. Mark it and pick any one other square to mark for free, right then. That square turns blue, counts toward a bingo, and can't be changed.
- **Two players on this device** is optional, for when you're sharing one phone or tablet.
- Marks, the movie title and the Light / Dark / Auto setting are saved in the browser.

## Changing the squares

The square lists live in `docs/index.html` and `ios/MovieBingo/Squares.swift`: two for Small Town (`SMALL_TOWN`, `SMALL_TOWN_MORE`) and three for Big Screen (`BIG_SCREEN`, `MOVIES`, `BIG_SCREEN_RARE`). Keep them identical
and in the same order, or card numbers will deal different cards on the web and in the app.
After changing `docs/index.html` or the icons, bump `VERSION` in `docs/sw.js` so installed copies update.

`python3 tools/make_artifact.py out.html` makes the Claude artifact copy of the page from `docs/index.html`.
