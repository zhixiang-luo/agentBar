"""Offline checks for the language picker, local images and release links."""

from pathlib import Path
import json
import re
import struct
import sys
from urllib.parse import unquote, urlsplit
import zlib

ROOT = Path(__file__).resolve().parent.parent
RAW = "https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/"
DOWNLOAD = "https://github.com/zhixiang-luo/agentBar/releases/download/"
PAGES = {"zh-Hans": ROOT / "README.md", "en": ROOT / "README.en.md"}
PAGES.update({p.stem.split(".")[-1]: p for p in (ROOT / "docs/i18n").glob("README.*.md")})


def check_png(file):
    """Check every chunk, including IDAT, without requiring an image library."""
    data = file.read_bytes()
    if not data.startswith(b"\x89PNG\r\n\x1a\n"):
        raise ValueError(f"Not a PNG: {file}")
    cursor = 8
    compressed = bytearray()
    while cursor + 12 <= len(data):
        length = struct.unpack_from(">I", data, cursor)[0]
        end = cursor + 8 + length
        chunk = data[cursor + 4:end]
        if end + 4 > len(data) or zlib.crc32(chunk) != struct.unpack_from(">I", data, end)[0]:
            raise ValueError(f"Corrupted PNG chunk: {file}")
        if chunk[:4] == b"IDAT":
            compressed.extend(chunk[4:])
        if chunk[:4] == b"IEND":
            if not compressed or not zlib.decompress(compressed):
                raise ValueError(f"Empty PNG: {file}")
            return
        cursor = end + 4
    raise ValueError(f"Truncated PNG: {file}")


def inspect_page(file):
    content = file.read_text(encoding="utf-8")
    if any(key in content for key in ("[[", "-~.png", "\ufffd")):
        raise ValueError(f"Unresolved template or invalid text in {file}")
    targets = set()
    downloads = set()
    urls = re.findall(r'(?:href|src)="([^"]+)"', content)
    urls.extend(re.findall(r'\]\(([^)\s]+)\)', content))
    for url in urls:
        if url.startswith(RAW):
            path = ROOT / unquote(url[len(RAW):])
        elif url.startswith(DOWNLOAD):
            version, name = url[len(DOWNLOAD):].split("/", 1)
            if name != "SHA256SUMS.txt" and not name.startswith("agentBar-" + version + "-"):
                raise ValueError(f"Version mismatch: {url}")
            downloads.add(url)
            continue
        elif urlsplit(url).scheme or url.startswith("#"):
            continue
        else:
            path = file.parent / unquote(urlsplit(url).path)
        path = path.resolve()
        if not path.is_relative_to(ROOT) or not path.exists():
            raise ValueError(f"Missing target in {file.name}: {url}")
        targets.add(path)
    missing = set(PAGES.values()) - {file} - targets
    if missing:
        raise ValueError(f"Incomplete language switcher in {file}: {missing}")
    return targets, downloads


def check_windows_previews(page, code, targets):
    """Each guide links both Windows layouts in both themes and shows one of each."""
    for prefix in ("tray", "tray-dark", "compact", "compact-dark", "settings", "languages", "detail"):
        if ROOT / "assets/windows" / f"{prefix}-{code}.png" not in targets:
            raise ValueError(f"Missing Windows {prefix} link for {code} in {page}")
    sources = re.findall(r'<img\b[^>]*\bsrc="([^"]+)"', page.read_text(encoding="utf-8"))
    for prefix in ("tray", "compact-dark"):
        if f"{RAW}assets/windows/{prefix}-{code}.png" not in sources:
            raise ValueError(f"Missing embedded Windows {prefix} preview for {code} in {page}")


def main():
    languages = re.search(r'var languages = \[\]string\{([^}]+)\}',
                          (ROOT / "Windows/language.go").read_text(encoding="utf-8"))
    if not languages or set(re.findall(r'"([^"]+)"', languages[1])) != set(PAGES):
        raise ValueError("Documentation and app languages differ")
    mac_source = (ROOT / "Sources/agentBar/Localization/AppLanguage.swift").read_text(encoding="utf-8")
    if set(re.findall(r'\w+ = "([\w-]+)"', mac_source.split("var id:", 1)[0])) != set(PAGES):
        raise ValueError("Documentation and macOS languages differ")
    mac = re.search(r'^VERSION="([\d.]+)"', (ROOT / "scripts/build-app.sh").read_text(), re.M)[1]
    metadata = json.loads((ROOT / "Windows/winres.json").read_text(encoding="utf-8"))
    win = metadata["RT_VERSION"]["#1"]["0000"]["info"]["0409"]["ProductVersion"]
    builds = [(mac, "macos.dmg"), (mac, "macos.zip"), (win, "windows-arm64.zip"), (win, "windows-x64.zip")]
    required = {f"{DOWNLOAD}v{version}/agentBar-v{version}-{suffix}" for version, suffix in builds}
    required.update(f"{DOWNLOAD}v{version}/SHA256SUMS.txt" for version in (mac, win))
    images = set()
    shared = None
    for code, page in PAGES.items():
        targets, downloads = inspect_page(page)
        if shared is None:
            shared = downloads
        if downloads != shared or not required <= downloads or len(downloads - required) != 1 or not any(
                url.endswith("-guides.zip") for url in downloads):
            raise ValueError(f"Check platform downloads and checksums in {page}")
        check_windows_previews(page, code, targets)
        overview = "ui-preview.png" if code == "zh-Hans" else f"macos/layouts-{code}.png"
        previews = [overview, f"macos/settings-{code}.png", f"macos/dual-dark-{code}.png",
                    f"macos/compact-{code}.png"]
        for name in previews:
            if ROOT / "assets" / name not in targets:
                raise ValueError(f"Missing macOS screenshot {name} in {page}")
        images.update(p for p in targets if p.suffix == ".png")
    windows_page = ROOT / "Windows/README.md"
    targets, _ = inspect_page(windows_page)
    check_windows_previews(windows_page, "zh-Hans", targets)
    images.update(p for p in targets if p.suffix == ".png")
    for image in images:
        check_png(image)
    print(f"Checked {len(PAGES)} languages, {len(images)} PNGs and {len(shared)} shared download links.")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, zlib.error) as error:
        sys.exit(str(error))
