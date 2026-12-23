#!/usr/bin/env python3
"""Parse one store's copy out of docs/play_store-retain/PLAY_STORE_DESCRIPTIONS.md.

Emits JSON on stdout:

    {"en-GB": {"title": "...", "short": "...", "full": "..."},
     "da-DK": {...}}

With --store app-store the languages are "en-GB" and "da", and the fields are
those of App Store Connect: name, subtitle, privacyPolicyUrl, description,
keywords, promotionalText. The description is Play's, in the same language.

Why this exists: the listing text is prose a person wrote and reviewed, and it
lives in the doc so it can be read and edited there. Re-typing it into an API
call is how a listing drifts from the copy that was approved.

Line wrapping. The doc is hard-wrapped at ~78 columns like every other document
in this repository — that is source formatting, not layout. Both stores render the
full description's newlines *literally*, so publishing it verbatim would break
every bullet mid-sentence at whatever column the author's editor happened to
wrap. Paragraphs and bullets are therefore unwrapped back into single lines,
and only deliberate structure is kept:

  * a blank line stays a blank line (paragraph break)
  * a line starting with a bullet begins a new bullet
  * an ALL-CAPS line on its own is a section heading and stays on its own line

Pass --verbatim to skip all of that and send exactly what is in the doc.
"""

import argparse
import json
import re
import sys

DOC = "docs/play_store-retain/PLAY_STORE_DESCRIPTIONS.md"

# "### Title (en-GB) — 29"  /  "### Full description (da-DK)"
HEADING = re.compile(r"^###\s+([A-Z][A-Za-z ]+?)(?:\s+\(([a-zA-Z-]+)\))?(?:\s+—.*)?$")
PLAY = {"Title": "title", "Short description": "short", "Full description": "full"}
APP_STORE = {
    "Name": "name",
    "Subtitle": "subtitle",
    "Keywords": "keywords",
    "Promotional text": "promotionalText",
}
# The stores' hard limits. Failing here beats a 400 from the API, and beats a
# silently truncated store page.
LIMITS = {
    "play": {"title": 30, "short": 80, "full": 4000},
    "app-store": {
        "name": 30,
        "subtitle": 30,
        "keywords": 100,
        "promotionalText": 170,
        "description": 4000,
        "privacyPolicyUrl": 255,
    },
}
BULLET = re.compile(r"^\s*[•\-\*]\s")
# A heading line the author wrote in caps, e.g. "THE TOOLS", "FREE AND PRIVATE".
CAPS_HEADING = re.compile(r"^[A-ZÆØÅ0-9][A-ZÆØÅ0-9 ,'&/-]*$")


def unwrap(text: str) -> str:
    """Join soft-wrapped continuation lines; keep real structure."""
    out: list[str] = []
    buffer: list[str] = []

    def flush() -> None:
        if buffer:
            out.append(" ".join(part.strip() for part in buffer))
            buffer.clear()

    for raw in text.split("\n"):
        line = raw.rstrip()
        if not line.strip():
            flush()
            out.append("")
            continue
        if BULLET.match(line) or CAPS_HEADING.match(line.strip()):
            flush()
            buffer.append(line.strip())
            continue
        buffer.append(line)
    flush()

    # Collapse any run of blank lines to exactly one.
    collapsed: list[str] = []
    for line in out:
        if line == "" and collapsed and collapsed[-1] == "":
            continue
        collapsed.append(line)
    return "\n".join(collapsed).strip()


def parse(path: str, section: str, fields: dict, verbatim: bool = False) -> dict:
    """The fenced value under every known heading of one "## " section."""
    with open(path, encoding="utf-8") as handle:
        lines = handle.read().split("\n")

    listings: dict = {}
    index = 0
    inside = False
    while index < len(lines):
        line = lines[index]
        if line.startswith("## "):
            inside = line.strip() == f"## {section}"
        match = HEADING.match(line) if inside else None
        if match and match.group(1) in fields:
            field, lang = fields[match.group(1)], match.group(2) or ""
            # The next fenced block is the value.
            index += 1
            while index < len(lines) and not lines[index].startswith("```"):
                index += 1
            index += 1
            body: list[str] = []
            while index < len(lines) and not lines[index].startswith("```"):
                body.append(lines[index])
                index += 1
            value = "\n".join(body).strip()
            if not verbatim and field == "full":
                value = unwrap(value)
            elif not verbatim:
                value = " ".join(value.split())
            listings.setdefault(lang, {})[field] = value
        index += 1
    return listings


def app_store(path: str) -> dict:
    listings = parse(path, "App Store", APP_STORE)
    play = parse(path, "Google Play", PLAY)
    shared = parse(path, "Both stores", {"Privacy policy address": "url"})
    for lang, fields in listings.items():
        for play_lang, play_fields in play.items():
            if play_lang.split("-")[0] == lang.split("-")[0]:
                fields["description"] = play_fields.get("full", "")
        fields["privacyPolicyUrl"] = shared.get("", {}).get("url", "")
    return listings


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--doc", default=DOC)
    parser.add_argument("--store", choices=sorted(LIMITS), default="play")
    parser.add_argument("--verbatim", action="store_true")
    args = parser.parse_args()

    if args.store == "play":
        listings = parse(args.doc, "Google Play", PLAY, args.verbatim)
    else:
        listings = app_store(args.doc)

    problems = []
    if len(listings) != 2:
        problems.append(f"expected two languages, found {sorted(listings)}")
    for lang, fields in sorted(listings.items()):
        for field, cap in LIMITS[args.store].items():
            length = len(fields.get(field, ""))
            if length == 0:
                problems.append(f"{lang}: missing {field}")
            elif length > cap:
                problems.append(f"{lang}: {field} is {length} chars (limit {cap})")
    if problems:
        for problem in problems:
            print(problem, file=sys.stderr)
        return 1

    json.dump(listings, sys.stdout, ensure_ascii=False, indent=2)
    print()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
