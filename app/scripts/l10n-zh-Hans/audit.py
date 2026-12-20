"""Every string literal shown by the UI that the table has no entry for.

    python3 app/scripts/l10n-zh-Hans/audit.py [REPO_ROOT]

An entry means its key, with each interpolation as %@. What is left is what SwiftUI shows
in English: a brand name on purpose, or a line the parts still need.

A literal is "shown" when it is the label of a view or control (Text, Button, Label,
TextField, SecureField, Toggle, Section, Picker, Menu, FormHeader, SectionHeader(text:),
OBSwitch(title:), .help, title:, hint:, placeholder:, detail:) and is not wrapped in L():
SwiftUI looks those up by their English wording, with each interpolation as %@.
"""

import glob
import os
import re
import sys

here = os.path.dirname(os.path.abspath(__file__))
root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, "..", "..", "..")
parts = os.path.join(here, "parts")
table = set()
for p in glob.glob(os.path.join(parts, "*.strings")):
    for m in re.finditer(r'^"((?:[^"\\]|\\.)*)"\s*=\s*"', open(p, encoding="utf-8").read(), re.M):
        table.add(m.group(1))

builders = (
    r"(?:Text|Button|Label|TextField|SecureField|Toggle|Section|Picker|Menu|NavigationLink|Link|Stepper|GroupBox"
    r"|DisclosureGroup|ContentUnavailableView|LinkButton|FormHeader|HelpButton|MenuButton)\("
)
lead = re.compile(
    r"(?:^|[^\w.])(?:" + builders + r"|\.help\(|SectionHeader\(text:\s*|OBSwitch\(title:\s*|FormHeader\("
    r"|(?<![\w.])title:\s*|(?<![\w.])hint:\s*|(?<![\w.])placeholder:\s*|(?<![\w.])detail:\s*)\s*\"((?:[^\"\\]|\\.)*)\""
)
interp = re.compile(r"\\\((?:[^()]|\([^()]*\))*\)")
unicode = re.compile(r"\\u\{([0-9A-Fa-f]+)\}")
seen = {}
files = glob.glob(os.path.join(root, "app/Sources/FreefallApp/**/*.swift"), recursive=True)
files += glob.glob(os.path.join(root, "app/Sources/FreefallClient/UI/**/*.swift"), recursive=True)
for f in sorted(files):
    if (
        "/build/" in f
        or f.endswith(("Shots.swift", "SelfTest.swift"))
        or "FixtureApp" in f
        or f.endswith("Localized.swift")
    ):
        continue
    for n, line in enumerate(open(f, encoding="utf-8"), 1):
        code = line if line.count('"') % 2 == 0 else line.split("//")[0]
        for m in lead.finditer(code):
            text = unicode.sub(lambda u: chr(int(u.group(1), 16)), m.group(1))
            text = interp.sub("%@", text).replace('\\"', '"')
            if not text or text.startswith("%@") or text in table:
                continue
            if not re.search(r"[A-Za-z]{2,}", text) and not text.isupper():
                continue
            seen.setdefault(text, []).append(f"{os.path.relpath(f, root)}:{n}")
for text, where in sorted(seen.items(), key=lambda kv: kv[1][0]):
    print(f"{where[0]:62s} {text[:120]!r}" + (f"   (+{len(where) - 1})" if len(where) > 1 else ""))
print(f"-- {len(seen)} shown literals with no table entry")
