#!/usr/bin/env python3
"""Galaxy Defender v1.0.1 UI touch/scroll regression checks (static)."""
from pathlib import Path
R = Path(__file__).resolve().parents[1]
project = (R / "project.godot").read_text(encoding="utf-8")
game = (R / "scripts/game.gd").read_text(encoding="utf-8")
ui = (R / "scripts/ui.gd").read_text(encoding="utf-8")
checks = {
    "touch-to-mouse input enabled": "pointing/emulate_mouse_from_touch=true" in project,
    "touch drag kept": "player.drag_touch(event.relative)" in game,
    "synthetic mouse filtered on mobile": 'OS.has_feature("mobile")' in game and 'OS.has_feature("web_android")' in game,
    "three adjustable sliders": ui.count("_touch_slider(content,") == 3,
    "touch slider +/- controls": "_adjust_slider" in ui and '_compact_button("+"' in ui and '_compact_button("-"' in ui,
    "settings touch scroll": "scroll.scroll_deadzone = 18" in ui,
    "statistics and list touch scroll": "scroller.scroll_deadzone = 12" in ui,
    "statistics value alignment": "number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT" in ui,
    "UI scrollbar text inset": ui.count('inset.add_theme_constant_override("margin_right", 18)') == 2,
}
for name, passed in checks.items():
    print(("PASS " if passed else "FAIL ") + name)
if not all(checks.values()):
    raise SystemExit(1)
print("v1.0.1 touch/scroll static checks passed; real Android UI test still needed.")
