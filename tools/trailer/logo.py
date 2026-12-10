"""Draws the logo at trailer size with tools/art/logo/make_logo.py: emblem.png (900 px), wordmark.png and
wordmark_tag.png (3120 wide), transparent.   python tools/trailer/logo.py <out dir>"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "art/logo"))
import make_logo as M  # noqa: E402

out = Path(sys.argv[1] if len(sys.argv) > 1 else "/tmp/trailer_logo")
M.render([
	(M.emblem_svg(900), out / "emblem.png", True),
	(M.svg(3120, 600, M.wordmark(780, 206, 1.0, tag=False), 1560, 300), out / "wordmark.png", True),
	(M.svg(3120, 760, M.wordmark(780, 206, 1.0, tag=True), 1560, 380), out / "wordmark_tag.png", True),
])
print("wrote", out)
