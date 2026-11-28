"""Render an SVG diagram to a high-resolution PNG with headless Chrome.

Usage:  python tool/manuscript/diagrams/render.py IN.svg OUT.png [scale]
"""

import pathlib
import re
import subprocess
import sys
import tempfile

CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"


def main() -> None:
    svg, png = pathlib.Path(sys.argv[1]).resolve(), pathlib.Path(sys.argv[2]).resolve()
    scale = sys.argv[3] if len(sys.argv) > 3 else "2"
    text = svg.read_text(encoding="utf-8")
    w, h = map(int, re.search(r'width="(\d+)" height="(\d+)"', text).groups())
    with tempfile.TemporaryDirectory() as tmp:
        page = pathlib.Path(tmp) / "page.html"
        page.write_text(
            "<!doctype html><html><head><meta charset='utf-8'><style>"
            "html,body{margin:0;padding:0;background:#fff}</style></head>"
            f"<body>{text}</body></html>", encoding="utf-8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                        f"--user-data-dir={tmp}\\profile",
                        f"--force-device-scale-factor={scale}",
                        f"--window-size={w},{h}", f"--screenshot={png}",
                        page.as_uri()], check=True, capture_output=True, timeout=120)
    print(f"{png} ({w}x{h} @ {scale}x)")


if __name__ == "__main__":
    main()
