"""Refresh only the download block using public GitHub release metadata."""
import json
import re
import sys
from pathlib import Path
from urllib.parse import quote

REPO = "https://github.com/Vintage-Player/RoastBridge"
START = "<!-- mac-downloads -->"
END = "<!-- /mac-downloads -->"


def version(tag):
    match = re.fullmatch(r"v?(\d+)\.(\d+)\.(\d+)(?:-(alpha|beta|rc)(?:\.(\d+))?)?", tag)
    if not match:
        return None
    major, minor, patch, stage, number = match.groups()
    return (int(major), int(minor), int(patch),
            ("alpha", "beta", "rc", None).index(stage), int(number or 0))


def download_block(releases):
    candidates = []
    for release in releases:
        tag = release["tag_name"]
        key = version(tag)
        if key is None or release["draft"] or not release["published_at"]:
            continue
        files = {}
        for asset in release["assets"]:
            name = asset["name"]
            if asset["state"] != "uploaded" or not asset["size"]:
                continue
            if re.fullmatch(r"RoastBridge[-.A-Za-z0-9_]*\.(dmg|zip)", name):
                files[name.rsplit(".", 1)[1]] = f"{REPO}/releases/download/{quote(tag)}/{quote(name)}"
        if "dmg" in files:
            candidates.append((key, tag, files))
    if not candidates:
        raise ValueError("No published Mac DMG found. README unchanged.")
    _, tag, files = max(candidates, key=lambda item: item[0])
    button = f'[![Download RoastBridge for Mac](docs/download-mac.svg)]({files["dmg"]})'
    links = [f'[Download for Mac (.dmg)]({files["dmg"]})']
    if "zip" in files:
        links.append(f'[ZIP]({files["zip"]})')
    links.append(f'[What’s new in {tag}]({REPO}/releases/tag/{tag})')
    return button + "\n\n" + " · ".join(links)


def refresh(text, releases):
    if text.count(START) != 1 or text.count(END) != 1 or text.index(END) < text.index(START):
        raise ValueError("Expected one download block")
    return text.split(START)[0] + START + "\n" + download_block(releases) + "\n" + END + text.split(END)[1]


if __name__ == "__main__":
    path = Path("README.md")
    path.write_text(refresh(path.read_text(), [json.loads(line) for line in sys.stdin if line.strip()]))
