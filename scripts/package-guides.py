"""Build the offline guide ZIP from the same Markdown and PNGs as GitHub.

Requires Python 3.10+ and Markdown 3.10 at build time. Readers need only a
browser. Run from the repository root with python3 scripts/package-guides.py.
"""
import hashlib
import html
import os
from pathlib import Path
import posixpath
import re
from urllib.parse import unquote, urlsplit
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

import markdown

ROOT = Path(__file__).resolve().parent.parent
REPO = "https://github.com/zhixiang-luo/agentBar"
RAW = "https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/"
# macOS and Windows can ship independently. Follow the shared guide link.
GUIDE = re.search(r'/releases/download/v(\d+\.\d+\.\d+)/agentBar-v\1-guides\.zip',
                  (ROOT / "README.md").read_text(encoding="utf-8"))
if not GUIDE:
    raise ValueError("Missing or inconsistent offline guide version in README.md")
VERSION = GUIDE[1]
NAME = f"agentBar-v{VERSION}-guides.zip"
OUTPUT = Path(os.getenv("AGENTBAR_DIST_DIR", ROOT / "dist" / ("v" + VERSION)))

LANGUAGES = {
    "zh-Hans": "简体中文", "zh-Hant": "繁體中文", "en": "English",
    "ja": "日本語", "ko": "한국어", "es": "Español", "fr": "Français",
    "de": "Deutsch", "pt-BR": "Português (Brasil)", "ru": "Русский",
}
PAGES = {
    ("README.md" if code == "zh-Hans" else "README.en.md" if code == "en"
     else f"docs/i18n/README.{code}.md"):
    ("index.html" if code == "zh-Hans" else f"{code}.html")
    for code in LANGUAGES
}
for page in ("Windows/README", "docs/ARCHITECTURE", "docs/PROVIDER_GUIDE",
             "docs/TESTING", "CONTRIBUTING", "CHANGELOG"):
    PAGES[page + ".md"] = page + ".html"

CSS = """
:root{color-scheme:light dark;--paper:#fafbfc;--ink:#182531;--muted:#536273;
--line:#dbe3e9;--well:#eef2f5;--accent:#047560;--card:#fff}
@media(prefers-color-scheme:dark){:root{--paper:#171a20;--ink:#edf3f9;
--muted:#b1bdcb;--line:#3a414d;--well:#292f39;--accent:#74d9bc;--card:#21252e}}
*{box-sizing:border-box}
body{margin:0;background:var(--paper);color:var(--ink);font:16px/1.75
-apple-system,BlinkMacSystemFont,"Segoe UI","Microsoft YaHei UI",sans-serif;
overflow-wrap:anywhere}
article{max-width:960px;margin:auto;padding:30px clamp(20px,5vw,56px) 80px}
a{color:var(--accent);text-underline-offset:.22em;text-decoration-thickness:1px}
a:hover{text-decoration-thickness:2px}
a:focus-visible{outline:2px solid var(--accent);outline-offset:4px}
p,ul{margin:1em 0}li+li{margin-top:.55em}ul,ol{padding-left:1.5em}
h1,h2,h3{line-height:1.32;letter-spacing:-.025em;overflow-wrap:break-word}
h1{font-size:2rem;margin:0 0 .7em}h2{margin:2.05em 0 .7em;font-size:1.6rem;
border-top:1px solid var(--line);padding-top:1.1em}
h3{font-size:1.18rem;margin:1.9em 0 .6em}
p[align=center]{text-align:center}p[align=center] a{display:inline-block}
p[align=center]:has(img[width="46%"]){display:grid;grid-template-columns:1fr 1fr;
gap:14px;align-items:center}img{display:block;max-width:100%;height:auto;
border-radius:14px;margin-inline:auto}img[width="46%"]{width:100%}
nav{display:flex;flex-wrap:wrap;gap:4px 10px;justify-content:center;margin:22px 0}
nav a,nav strong{display:inline-block;text-decoration:none;padding:.24em .55em;
border-radius:8px;font-size:.93em}nav strong{background:var(--accent);color:var(--paper)}
nav a:hover{background:var(--well)}table{width:100%;border-collapse:collapse;
background:var(--card);font-size:.94em;line-height:1.62}
th,td{text-align:start;padding:12px;border:1px solid var(--line);vertical-align:top}
th{background:var(--well)}code{font: .9em/1.65 ui-monospace,Consolas,monospace;
background:var(--well);border-radius:.3em;padding:.1em .25em}
pre{padding:18px 20px;border-radius:12px;background:var(--well);white-space:pre-wrap;
overflow-wrap:anywhere}pre code{padding:0}blockquote{color:var(--muted);
border-left:3px solid var(--line);padding-inline:1em;margin-inline:0}
@media(max-width:620px){body{font-size:15px}th,td{padding:7px}
p[align=center]:has(img[width="46%"]){grid-template-columns:1fr}
table:has(th:nth-child(3)) tr{display:block;border:1px solid var(--line);padding:8px}
table:has(th:nth-child(3)) td{display:block;border:none}
table:has(th:nth-child(3)) td:first-child{font-weight:650}
table:has(th:nth-child(3)) thead{display:none}}
"""


def make_page(src, dest, included):
    code = Path(dest).stem
    if code not in LANGUAGES:
        code = "zh-Hans"
    md = (ROOT / src).read_text(encoding="utf-8")
    md = re.sub(r'<!-- offline-link -->.*?<!-- /offline-link -->', '', md, flags=re.S)
    markup = markdown.markdown(md, extensions=["tables", "fenced_code", "sane_lists"])
    origin = posixpath.dirname(src)
    folder = posixpath.dirname(dest) or "."

    def rewrite(m):
        kind, url = m.groups()
        if url.startswith(RAW):
            target = url[len(RAW):]
        elif url.startswith("#") or urlsplit(url).scheme:
            if kind == "src":
                raise ValueError(f"External image in {src}: {url}")
            return m.group()
        else:
            target = posixpath.normpath(posixpath.join(origin, unquote(urlsplit(url).path)))
        target = PAGES.get(target, target)
        if target in included:
            url = posixpath.relpath(target, folder)
        else:
            if kind == "src" or target.endswith((".png", ".html", ".md")):
                raise ValueError(f"Missing offline target {target} in {src}")
            view = "tree" if (ROOT / target).is_dir() else "blob"
            url = f"{REPO}/{view}/main/{target}"
        return f'{kind}="{html.escape(url, quote=True)}"'

    markup = re.sub(r'(href|src)="([^"]+)"', rewrite, markup)
    if src == "README.md" or src.startswith("docs/i18n/") or src == "README.en.md":
        links = []
        for key, label in LANGUAGES.items():
            href = "index.html" if key == "zh-Hans" else key + ".html"
            links.append(f'<strong aria-current="page">{label}</strong>' if code == key
                         else f'<a lang="{key}" href="{href}">{label}</a>')
        markup, count = re.subn(r'<p align="center">\s*(?:<strong>|<a href="[^"]+">)简体中文.*?</p>',
                                "<nav>" + "\n".join(links) + "</nav>", markup, count=1, flags=re.S)
        if count != 1:
            raise ValueError(f"Missing language picker in {src}")
    else:
        markup = '<a href="' + posixpath.relpath("index.html", folder) + '">← agentBar</a>' + markup
    return f"""<!doctype html>
<html lang="{code}"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<meta name="referrer" content="no-referrer">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; img-src 'self' file:; style-src 'unsafe-inline'">
<title>agentBar · {LANGUAGES[code]}</title><style>{CSS}</style></head>
<body><article>{markup}</article></body></html>""".encode("utf-8")


def main():
    # Bundle only public documentation assets. No binaries, profiles or caches.
    assets = set()
    for src in PAGES:
        text = (ROOT / src).read_text(encoding="utf-8")
        assets.update(re.findall(r"assets/(?:[a-zA-Z0-9_-]+/)*[a-zA-Z0-9_-]+\.png", text))
    items = {path: (ROOT / path).read_bytes() for path in [*assets, "LICENSE", "docs/prototype.html"]}
    included = set(items) | set(PAGES.values())
    for src, dest in PAGES.items():
        items[dest] = make_page(src, dest, included)
    OUTPUT.mkdir(parents=True, exist_ok=True)
    path = OUTPUT / NAME
    with ZipFile(path, "w") as archive:
        for name, content in sorted(items.items()):
            part = ZipInfo(name)
            part.compress_type = ZIP_DEFLATED
            part.external_attr = 0o100644 << 16
            archive.writestr(part, content)
    print(hashlib.sha256(path.read_bytes()).hexdigest(), NAME)


if __name__ == "__main__":
    main()
