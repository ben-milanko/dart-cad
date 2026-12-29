#!/usr/bin/env python3
"""Checks the localized store metadata and screenshot captions.

For every App Store and Google Play locale under app/fastlane/metadata/
and every caption file under doc/screenshots/captions/:

  * every field is present and non-empty,
  * every field is within its store's character limit,
  * App Store copy, release notes and captions never name another
    platform (Apple Guideline 2.3.10); only the Play full description
    may.

Run from anywhere:  python3 tool/check_store_metadata.py
Exits non-zero and lists every problem when something is off.
"""

from __future__ import annotations

import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
META = ROOT / "app" / "fastlane" / "metadata"
CAPTIONS = ROOT / "doc" / "screenshots" / "captions"
NOTES = ROOT / "app" / "release-notes"

# Check the notes for the app version and Play build that will ship.
manifest = (ROOT / "app" / "pubspec.yaml").read_text(encoding="utf-8")
version = re.search(r"^version: (\d+\.\d+\.\d+)\+(\d+)$", manifest, re.MULTILINE)
if not version:
    sys.exit("Expected version: major.minor.patch+build in app/pubspec.yaml")
VERSION, VERSION_CODE = version.groups()

IOS_LOCALES = (
    "en-US ar-SA de-DE es-ES fr-FR hi id it ja ko nl-NL pl pt-BR ru th tr uk "
    "vi zh-Hans zh-Hant"
).split()
ANDROID_LOCALES = (
    "en-US en-GB ar de-DE es-ES fr-FR hi-IN id it-IT ja-JP ko-KR nl-NL pl-PL "
    "pt-BR ru-RU th tr-TR uk vi zh-CN zh-TW"
).split()
CAPTION_LOCALES = (
    "en en_GB ar de es fr hi id it ja ko nl pl pt ru th tr uk vi zh zh_Hant"
).split()

IOS_FIELDS = {
    "name.txt": 30,
    "subtitle.txt": 30,
    "promotional_text.txt": 170,
    "keywords.txt": 100,
    "description.txt": 4000,
    "release_notes.txt": 4000,
}
ANDROID_FIELDS = {
    "title.txt": 30,
    "short_description.txt": 80,
    "full_description.txt": 4000,
    f"changelogs/{VERSION_CODE}.txt": 500,
}

# Other platforms, in Latin script and in the transliterations the
# translations would use. Case-sensitive where the word is also an
# ordinary noun ("windows", "linux" never is, "web" in any case is).
_PLATFORM_PATTERNS = [
    r"(?i:\bandroid\b)",
    r"\bWindows\b",
    r"(?i:\blinux\b)",
    r"(?i:\bweb\b)",
    r"(?i:\bchromebook\b)",
    r"(?i:\bubuntu\b)",
    r"安卓|アンドロイド|안드로이드|(?i:андроид|андроїд)|أندرويد|एंड्रॉइड|แอนดรอยด์",
    r"ウィンドウズ|윈도우|(?i:виндовс)|ويندوز|विंडोज़|วินโดวส์",
    r"リナックス|리눅스|(?i:линукс)|لينكس|लिनक्स|ลินุกซ์",
    r"网页|網頁|ウェブ|웹|(?i:веб)|الويب|वेब|เว็บ",
]
PLATFORM = re.compile("|".join(f"(?:{p})" for p in _PLATFORM_PATTERNS))

problems: list[str] = []


def read(path: pathlib.Path) -> str | None:
    if not path.is_file():
        problems.append(f"missing: {path.relative_to(ROOT)}")
        return None
    text = path.read_text(encoding="utf-8").rstrip("\n")
    if not text.strip():
        problems.append(f"empty: {path.relative_to(ROOT)}")
        return None
    return text


def check_limit(path: pathlib.Path, text: str, limit: int) -> None:
    n = len(text)
    if n > limit:
        problems.append(f"too long: {path.relative_to(ROOT)} ({n} > {limit})")


def check_no_platforms(path: pathlib.Path, text: str, label: str = "") -> None:
    m = PLATFORM.search(text)
    if m:
        where = f"{path.relative_to(ROOT)}{label}"
        problems.append(f"2.3.10: {where} names a platform: {m.group(0)!r}")


def check_ios() -> None:
    for loc in IOS_LOCALES:
        for field, limit in IOS_FIELDS.items():
            p = META / "ios" / loc / field
            text = read(p)
            if text is None:
                continue
            check_limit(p, text, limit)
            check_no_platforms(p, text)
            if field == "description.txt" and "<" in text:
                problems.append(f"markup: {p.relative_to(ROOT)} must be plain text")
            if field == "keywords.txt" and re.search(r"[,，、]\s", text):
                problems.append(f"keywords: {p.relative_to(ROOT)} has a space after a comma")
            if field in ("name.txt", "subtitle.txt", "keywords.txt") and "\n" in text:
                problems.append(f"newline: {p.relative_to(ROOT)} must be one line")


def check_android() -> None:
    for loc in ANDROID_LOCALES:
        for field, limit in ANDROID_FIELDS.items():
            p = META / "android" / loc / field
            text = read(p)
            if text is None:
                continue
            check_limit(p, text, limit)
            # Only the Play full description may name other platforms.
            if field != "full_description.txt":
                check_no_platforms(p, text)
            if field in ("title.txt", "short_description.txt") and "\n" in text:
                problems.append(f"newline: {p.relative_to(ROOT)} must be one line")


def check_release_notes() -> None:
    for name, limit in ((f"{VERSION}-stores.txt", 500), (f"{VERSION}-appstore.txt", 4000)):
        p = NOTES / name
        text = read(p)
        if text is None:
            continue
        check_limit(p, text, limit)
        check_no_platforms(p, text)


def check_captions() -> None:
    en_path = CAPTIONS / "en.json"
    keys = set(json.loads(en_path.read_text(encoding="utf-8"))["captions"])
    for loc in CAPTION_LOCALES:
        p = CAPTIONS / f"{loc}.json"
        if not p.is_file():
            problems.append(f"missing: {p.relative_to(ROOT)}")
            continue
        try:
            data = json.loads(p.read_text(encoding="utf-8"))
        except json.JSONDecodeError as e:
            problems.append(f"bad JSON: {p.relative_to(ROOT)}: {e}")
            continue
        caps = data.get("captions", {})
        for k in sorted(keys - set(caps)):
            problems.append(f"captions: {p.relative_to(ROOT)} lacks {k}")
        for k in sorted(set(caps) - keys):
            problems.append(f"captions: {p.relative_to(ROOT)} has unknown key {k}")
        for k, v in caps.items():
            for part in ("headline", "subtitle"):
                s = (v or {}).get(part, "")
                if not s.strip():
                    problems.append(f"captions: {p.relative_to(ROOT)} {k}.{part} is empty")
                    continue
                check_no_platforms(p, s, f" {k}.{part}")
                # Headlines set large: keep them to one short line.
                if part == "headline" and ("\n" in s or len(s) > 40):
                    problems.append(
                        f"captions: {p.relative_to(ROOT)} {k}.headline is too long ({len(s)})"
                    )


def main() -> int:
    check_ios()
    check_android()
    check_release_notes()
    check_captions()
    for prob in problems:
        print(prob)
    total = len(IOS_LOCALES) + len(ANDROID_LOCALES)
    if problems:
        print(f"\n{len(problems)} problem(s).")
        return 1
    print(
        f"OK: {len(IOS_LOCALES)} App Store + {len(ANDROID_LOCALES)} Play locales "
        f"({total} listings), {len(CAPTION_LOCALES)} caption files."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
