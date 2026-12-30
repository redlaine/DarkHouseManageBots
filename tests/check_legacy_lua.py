"""Guard WoW 3.3.5a's Lua 5.1 closure limits.

If luac5.1 is installed, also compile every TOC-loaded file with it.
Otherwise texluac's listing provides a conservative upvalue check: unlike Lua
5.1, Lua 5.3 includes _ENV as an upvalue. Leave at least five spare slots.
This listing check is not a substitute for running inside WoW or luac5.1.
"""
import argparse
from pathlib import Path
import re
import shutil
import subprocess

parser = argparse.ArgumentParser()
parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
args = parser.parse_args()
root = args.root.resolve()
toc = root / "DarkHouseManageBots.toc"
files = [root / l.strip() for l in toc.read_text(encoding="utf-8-sig").splitlines()
         if l.strip().lower().endswith(".lua") and not l.lstrip().startswith("#")]
assert files, "No loaded Lua files found"
compiler = shutil.which("luac5.1") or shutil.which("luac-5.1")
listing_compiler = shutil.which("texluac")
assert listing_compiler, "texluac required for closure headroom check"
worst = (0, "")
failures = []
for path in files:
    if compiler:
        subprocess.run([compiler, "-p", str(path)], check=True)
    listing = subprocess.check_output([listing_compiler, "-l", "-l", "-p", path.name],
                                      cwd=root, text=True, encoding="utf-8", errors="replace")
    location = path.name
    for line in listing.splitlines():
        if re.match(r"^(main|function) <", line):
            location = re.search(r"<([^>]+)>", line).group(1)
        match = re.search(r"\b(\d+) upvalues,", line)
        if match:
            count = int(match.group(1))
            if count > worst[0]:
                worst = (count, location)
            if count > 55:
                failures.append(f"{location}: {count} upvalues (budget: 55)")
if failures:
    raise SystemExit("FAIL closure budget:\n" + "\n".join(failures))
print(f"PASS: {len(files)} TOC Lua files; maximum {worst[0]} upvalues at {worst[1]}; "
      "budget 55 (WoW limit 60).")
print("Native Lua 5.1 syntax: " + ("PASS" if compiler else "compiler unavailable; texluac listing used."))
