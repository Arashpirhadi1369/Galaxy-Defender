#!/usr/bin/env python3
"""Detect GDScript mixed indentation that can cause parse errors in Godot.
Runs without Godot; this is not a substitute for Godot's parser.
"""
from pathlib import Path
import sys
root = Path(__file__).resolve().parents[1]
problems = []
for path in sorted(root.rglob("*.gd")):
    lines = path.read_text(encoding="utf-8").splitlines()
    tabs = [(n,l) for n,l in enumerate(lines,1) if l.startswith("\t")]
    spaces = [(n,l) for n,l in enumerate(lines,1) if l.startswith(" ")]
    if tabs and spaces:
        for n,l in spaces:
            problems.append(f"{path.relative_to(root)}:{n}: spaces in a tab-indented file")
    for n,l in enumerate(lines,1):
        leading=l[:len(l)-len(l.lstrip(" \t"))]
        if " " in leading and "\t" in leading:
            problems.append(f"{path.relative_to(root)}:{n}: mixed indentation on one line")
if problems:
    print("FAIL: indentation issues:")
    print("\n".join(problems[:60]))
    sys.exit(1)
print("PASS: GDScript files have internally consistent indentation.")
print("Note: Run Godot to validate parsing and game behavior.")
