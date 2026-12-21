"""Prepares texture import settings for one export target, so each build only carries what its GPU family can read.

python3 tools/platform.py Windows|Linux|Android|Sunucu
Android textures are limited to 1024 px (scenery and pedestrians 512 px) to stay inside phone memory. Run it on a fresh checkout or a copy: it edits project.godot and *.import.
"""
import pathlib, re, sys
target = sys.argv[1]; root = pathlib.Path(__file__).resolve().parent.parent; mobile = target == "Android"
p = root / "project.godot"; t = p.read_text()
t = re.sub(r"(import_s3tc_bptc=)\w+", r"\g<1>" + str(not mobile).lower(), t); t = re.sub(r"(import_etc2_astc=)\w+", r"\g<1>" + str(mobile).lower(), t); p.write_text(t)
limit = 1024 if mobile else 64 if target == "Sunucu" else 0; n = 0
if limit:
    for f in (root / "assets").rglob("*.import"):
        s = f.read_text()
        if 'importer="texture"' not in s or "/ui/" in f.as_posix() or f.name.startswith(("map.jpg", "height", "splat")): continue
        lim = 512 if mobile and ("/env/" in f.as_posix() or "/npc/" in f.as_posix()) else 2048 if mobile and ("/hdri/" in f.as_posix() or "/signs/" in f.as_posix() or f.name.startswith("rooms")) else limit
        q = re.sub(r"process/size_limit=\d+", f"process/size_limit={lim}", s)
        if q != s: f.write_text(q); n += 1
print(target, "hazır,", n, "doku sınırlandı")
