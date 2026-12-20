#!/usr/bin/env python3
"""Writes the Solar icons listed in Scripts/icons.txt into Steady/Resources/Assets.xcassets/Solar/
as template SVG imagesets (vector preserved). Source: npm @iconify-json/solar (CC BY 4.0,
"Solar Icon Set by 480 Design"). Usage: python3 Scripts/gen-icons.py path/to/icons.json"""
import json, pathlib, shutil, sys

root = pathlib.Path(__file__).resolve().parent.parent
names = [l.strip() for l in (root / "Scripts/icons.txt").read_text().splitlines()
         if l.strip() and not l.startswith("#")]
data = json.loads(pathlib.Path(sys.argv[1]).read_text())
w, h = data.get("width", 24), data.get("height", 24)
out = root / "Steady/Resources/Assets.xcassets/Solar"
shutil.rmtree(out, ignore_errors=True)
out.mkdir(parents=True)
(out / "Contents.json").write_text(json.dumps({"info": {"author": "xcode", "version": 1},
                                               "properties": {"provides-namespace": True}}, indent=2))
for n in names:
    body = data["icons"][n]["body"].replace("currentColor", "#000")
    s = out / f"{n}.imageset"
    s.mkdir()
    (s / f"{n}.svg").write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{body}</svg>\n')
    (s / "Contents.json").write_text(json.dumps({
        "images": [{"filename": f"{n}.svg", "idiom": "universal"}],
        "info": {"author": "xcode", "version": 1},
        "properties": {"preserves-vector-representation": True, "template-rendering-intent": "template"},
    }, indent=2))
print(f"{len(names)} icons -> {out.relative_to(root)}")
