"""Turn docs/index.html into the Claude artifact version of the page.

The artifact is a complete HTML document like the GitHub Pages one, but without the parts the
artifact host can't use (home-screen install, service worker, ?card= links in its own URL, link
previews), and with ARTIFACT switched on so sharing links point at the GitHub Pages site.

Usage: python3 tools/make_artifact.py OUTPUT.html
"""
import sys
from pathlib import Path

src = (Path(__file__).resolve().parent.parent / "docs" / "index.html").read_text()

SEARCH = ('<meta name="claude:search" content="A bingo card to play while watching a Christmas movie. '
          'Tap squares as clichés happen on screen, from cozy small-town romances to holiday classics, '
          'and race friends to five in a row. Festive red, green and gold, with falling snow.">')

drop_lines = (
    '<meta name="theme-color"', '<meta name="apple-', '<meta name="mobile-web-app',
    '<meta property="og:', '<link rel="icon"', '<link rel="apple-touch-icon"', '<link rel="manifest"',
)
out = [line for line in src.splitlines() if not line.strip().startswith(drop_lines)]
text = "\n".join(out) + "\n"

assert text.lower().startswith("<!doctype html>"), "page must start with a doctype"
text = "<!DOCTYPE html>" + text[len("<!doctype html>"):]
assert text.count("<title>Mistletoe Movie Bingo</title>") == 1
text = text.replace("<title>Mistletoe Movie Bingo</title>", "<title>Mistletoe Movie Bingo</title>\n" + SEARCH, 1)
assert text.count("const ARTIFACT = false;") == 1, "expected one ARTIFACT flag"
text = text.replace("const ARTIFACT = false;", "const ARTIFACT = true;")

Path(sys.argv[1]).write_text(text)
print("wrote", sys.argv[1], len(text), "bytes")
