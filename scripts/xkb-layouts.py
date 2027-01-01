"""Print layout IDs from an xkeyboard-config rules/base.lst file."""

import re
import sys
from pathlib import Path

if len(sys.argv) != 2:
    raise SystemExit("usage: xkb-layouts.py PATH_TO_BASE.LST")

section = ""
layouts = set()
for line in Path(sys.argv[1]).read_text(encoding="utf-8").splitlines():
    if line.startswith("!"):
        section = line[1:].strip()
    elif section == "layout" and (match := re.match(r"^\s+(\S+)\s+.*$", line)):
        layouts.add(match[1])
    elif section == "variant" and (match := re.match(r"^\s+(\S+)\s+([^:\s]+):", line)):
        layouts.add(f"{match[2]}-{match[1]}")

if not layouts:
    raise SystemExit("No XKB layouts found")

print("\n".join(sorted(layouts)))
