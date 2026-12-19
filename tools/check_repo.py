"""Offline checks for the project guides and the preserved Telegram archive."""
from functools import lru_cache
from hashlib import sha256
from pathlib import Path
import re
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parents[1]
APP = ROOT / "android-app"


@lru_cache(maxsize=None)
def anchors(page):
    """The guides use explicit ids and simple GitHub heading anchors."""
    text = page.read_text(encoding="utf-8")
    ids = set(re.findall(r'<a\s+id="([^"]+)"', text))
    for heading in re.findall(r"^#+ (.+)$", text, re.MULTILINE):
        ids.add(re.sub(r"[^\w -]", "", heading.strip().lower()).replace(" ", "-"))
    return ids


def check_guides():
    pages = list(ROOT.glob("*.md")) + list(APP.glob("*.md"))
    for folder in ("docs", "apps-script", "android-app/docs", "android-app/migration"):
        pages.extend((ROOT / folder).rglob("*.md"))

    errors = []
    checked = 0
    for source in pages:
        body = source.read_text(encoding="utf-8")
        links = re.findall(r'\]\(([^ )]+)\)|(?:href|src)="([^"]+)"', body)
        for md, html in links:
            link = md or html
            ref = urlsplit(link)
            if ref.scheme or ref.netloc:
                continue
            checked += 1
            target = (source.parent / unquote(ref.path)).resolve() if ref.path else source
            if not target.is_relative_to(ROOT) or not target.exists():
                errors.append(f"{source.relative_to(ROOT)} -> {link}")
            elif ref.fragment and target.suffix == ".md" and unquote(ref.fragment) not in anchors(target):
                errors.append(f"{source.relative_to(ROOT)} -> {link} (anchor)")
    spec = (APP / "pubspec.yaml").read_text(encoding="utf-8")
    version = re.search(r"^version:\s*(\S+)", spec, re.MULTILINE).group(1)
    for name in ("README.md", "README.ar.md", "android-app/README.md", "CHANGELOG.md"):
        if version not in (ROOT / name).read_text(encoding="utf-8"):
            errors.append(f"{name} must reference {version}")
    if errors:
        raise SystemExit("\n".join(errors))
    print(f"PASS {len(pages)} guides, {checked} local links, Android {version}")


def check_archive():
    manifest = (ROOT / "SHA256SUMS").read_text(encoding="utf-8").splitlines()
    expected = {}
    for line in manifest:
        digest, name = line.split("  ", 1)
        if name in expected:
            raise SystemExit(f"Duplicate archive entry: {name}")
        expected[name] = digest
    actual = {
        file.relative_to(ROOT).as_posix(): sha256(file.read_bytes()).hexdigest()
        for file in (ROOT / "archive").rglob("*") if file.is_file()
    }
    changed = sorted(key for key in set(expected) | set(actual) if expected.get(key) != actual.get(key))
    if changed:
        raise SystemExit("Archive differs from SHA256SUMS:\n" + "\n".join(changed))
    if (ROOT / "apps-script/Code.gs").read_bytes() != (ROOT / "archive/Masarefi-5.txt").read_bytes():
        raise SystemExit("V5 script differs from the archived source")
    print(f"PASS {len(actual)} archive files and V5 source")


if __name__ == "__main__":
    check_archive()
    check_guides()
