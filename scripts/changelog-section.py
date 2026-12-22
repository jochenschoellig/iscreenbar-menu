#!/usr/bin/env python3
"""Prints the section of CHANGELOG.md for one version, without its heading, for the notes of a
GitHub release: scripts/changelog-section.py 0.1.0. Exits with an error if the section is
missing or empty."""
import pathlib
import re
import sys

if len(sys.argv) != 2:
    sys.exit("usage: changelog-section.py <version>")
version = sys.argv[1]
text = (pathlib.Path(__file__).resolve().parent.parent / "CHANGELOG.md").read_text()
match = re.search(rf"^## \[{re.escape(version)}\][^\n]*\n(.*?)(?=^## |^\[[^\]]+\]: )", text, re.M | re.S)
section = match.group(1).strip() if match else ""
if not section:
    sys.exit(f"CHANGELOG.md has no notes for {version}; add them under ## [{version}].")
print(section)
