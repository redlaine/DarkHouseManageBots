"""Check every Cyrillic source UI string has an explicit entry in all 4 translations."""
import json
import re
from pathlib import Path

root = Path(__file__).resolve().parents[1]
rx = re.compile(r'"(?:\\.|[^"\\])*"')
entries = {}
for line in (root / "Locale.lua").read_text().splitlines():
    if line.startswith("Entry("):
        key, *translations = [json.loads(s) for s in rx.findall(line)]
        assert len(translations) == 4 and all(translations), key
        assert key not in entries, key
        for value in translations:
            assert value.count("%s") == key.count("%s"), (key, value)
        entries[key] = translations
keys = set()
for filename in ("Commands.lua", "Main.lua", "Dashboard.lua", "Composition.lua", "QuickRecruit.lua", "Protocol.lua"):
    for value in rx.findall((root / filename).read_text()):
        if re.search(r"[А-Яа-яЁё]", value):
            # The dashboard's explicit search case-folding alphabets are data, not UI.
            if value.startswith('"АБВГ') or value.startswith('"абвг'):
                continue
            keys.add(json.loads(value))
assert not (keys - entries.keys()), keys - entries.keys()
assert not (entries.keys() - keys), entries.keys() - keys
print(f"PASS localization: {len(keys)} UI source strings, {4*len(keys)} non-Russian translations; matching placeholders")
