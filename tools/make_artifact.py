"""Turn docs/index.html into the Claude artifact version of the page.

The artifact host supplies its own <html>/<head>/<body>, safe-area padding and viewport tag,
and doesn't support installing, service workers or ?card= links, so those parts are removed
and ARTIFACT is switched on.

Usage: python3 tools/make_artifact.py OUTPUT.html
"""
import re
import sys
from pathlib import Path

src = (Path(__file__).resolve().parent.parent / "docs" / "index.html").read_text()

drop_lines = (
    "<!doctype html>", '<html lang="en">', "<head>", "</head>", "<body>", "</body>", "</html>",
    "<meta charset=", '<meta name="viewport"', '<meta name="theme-color"', '<meta name="apple-',
    '<meta name="mobile-web-app', '<meta property="og:', '<link rel="icon"', '<link rel="apple-touch-icon"',
    '<link rel="manifest"', "padding-top: env(safe-area-inset-top", "padding-bottom: env(safe-area-inset-bottom",
)
out = [line for line in src.splitlines() if not line.strip().startswith(drop_lines)]
text = "\n".join(out) + "\n"

text = text.replace("<title>Mistletoe Movie Bingo</title>",
                    '<title>Mistletoe Movie Bingo</title>\n<meta name="claude:viewport-fit-sides" content="cover">', 1)
count = text.count("const ARTIFACT = false;")
assert count == 1, "expected one ARTIFACT flag"
text = text.replace("const ARTIFACT = false;", "const ARTIFACT = true;")
assert not re.search(r"<(html|head|body)\b", text), "document tags left over"

Path(sys.argv[1]).write_text(text)
print("wrote", sys.argv[1], len(text), "bytes")
