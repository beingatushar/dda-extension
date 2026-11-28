#!/usr/bin/env bash
set -euo pipefail

echo "Applying fixes to DDA extension codebase..."

# 1. Fix syntax/operator spacing typos in popup.js and upgrade_and_commit.sh
for target in popup.js upgrade_and_commit.sh; do
  if [ -f "$target" ]; then
    python3 -c '
import pathlib, sys
p = pathlib.Path(sys.argv[1])
txt = p.read_text(encoding="utf-8")
updated = txt.replace("typeof$(", "typeof $(").replace("if ($&&", "if ($ &&")
if txt != updated:
    p.write_text(updated, encoding="utf-8")
    print(f"  [OK] Fixed operator spacing in {p}")
else:
    print(f"  [SKIP] No changes needed in {p}")
' "$target"
  fi
done

# 2. Add missing profiles (anshika, aditya, lakshay) to profiles/profiles.json if present
if [ -f "profiles/profiles.json" ]; then
  python3 -c '
import json, pathlib
p = pathlib.Path("profiles/profiles.json")
profiles = json.loads(p.read_text(encoding="utf-8"))
added = []
for name in ["anshika", "aditya", "lakshay"]:
    if pathlib.Path(f"profiles/{name}/data.json").exists() and name not in profiles:
        profiles.append(name)
        added.append(name)
if added:
    p.write_text(json.dumps(profiles, indent=2) + "\n", encoding="utf-8")
    print(f"  [OK] Added {added} to profiles/profiles.json")
else:
    print("  [SKIP] profiles/profiles.json already up to date")
'
fi

# 3. Clean up duplicate word typo in profiles/anshika/data.json ("25 FT ROAD ROAD" -> "25 FT ROAD")
if [ -f "profiles/anshika/data.json" ]; then
  python3 -c '
import json, pathlib
p = pathlib.Path("profiles/anshika/data.json")
data = json.loads(p.read_text(encoding="utf-8"))
changed = False
if data.get("correspondence_address_street") == "25 FT ROAD ROAD":
    data["correspondence_address_street"] = "25 FT ROAD"
    changed = True
if data.get("bank_name") == "ICICI Bank" and str(data.get("bank_id")) != "10":
    data["bank_id"] = "10"
    changed = True
if changed:
    p.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
    print("  [OK] Updated profiles/anshika/data.json")
else:
    print("  [SKIP] profiles/anshika/data.json already clean")
'
fi

# 4. Commit changes if inside a git repository
if [ -d ".git" ]; then
  git add -A
  if ! git diff --cached --quiet; then
    git commit -m "fix(autofill): fix typeof $ syntax error in popup.js and register new profiles"
    echo "  [OK] Committed changes to git."
  else
    echo "  [SKIP] No git changes to commit."
  fi
fi

echo "Done! Reload the unpacked extension at chrome://extensions."
