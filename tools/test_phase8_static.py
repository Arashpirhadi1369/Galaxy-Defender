#!/usr/bin/env python3
"""Final-phase offline regression guards. NOT the Godot parser or a device test."""
from pathlib import Path
import sys
R=Path(__file__).resolve().parents[1]
files={x:(R/x).read_text(encoding="utf-8") for x in ["project.godot", "scripts/game.gd", "scripts/ui.gd", "scripts/save_data.gd", "scripts/progression.gd"]}
project,game,ui,save,progression=(files[k] for k in files)
checks={
 "version metadata":'config/version="1.0.1"' in project,
 "countdown state":"resume_countdown" in game and "func _begin_countdown(" in game and "func set_countdown(" in ui,
 "freeze gameplay during countdown":"if resume_countdown > 0.0:" in game.split("func _tick(dt: float) -> void:")[1].split("func _spawn_director")[0],
 "resume countdown":"_begin_countdown(2.0)" in game and "_begin_countdown(3.0)" in game,
 "backup for saved games":"BACKUP_PATH" in save and "DirAccess.copy_absolute" in save and "config.load(BACKUP_PATH)" in save,
 "backward-compatible pilot fields":"wallet" in save and "owned_ships" in save and "upgrades" in save and "best_campaign" in save and "best_endless" in save,
 "accessible visuals":"screen_shake_enabled" in save and "screen_shake_enabled" in game and "screen_shake_enabled" in ui,
 "first run tutorial":"runs_started" in game and "func show_help(" in ui and "START CAMPAIGN" in ui,
 "visible release info":"v1.0.1" in ui and "func show_about(" in ui,
 "about wiring":"signal about_requested" in ui and "ui.about_requested.connect(_show_about)" in game,
 "debug controls hidden in release":"if OS.is_debug_build():" in ui.split("func show_help() -> void:")[1].split("func show_about")[0],
 "core modes preserved":all(s in game for s in ["_start_endless", "_start_campaign_stage", "_start_practice", "_purchase_upgrade", "_checkpoint_progress"]),
 "campaign data present":"FRONTIER" in (R/"scripts/wave_data.gd").read_text(encoding="utf-8") and "FINAL HORIZON" in (R/"scripts/wave_data.gd").read_text(encoding="utf-8"),
 "no bundled signing secrets":not list(R.rglob("*.keystore")) and not list(R.rglob("*.jks")),
 "UI parentheses balanced":ui.count('(')==ui.count(')'),
}
fail=[k for k,v in checks.items() if not v]
for k,v in checks.items(): print(("PASS " if v else "FAIL ")+k)
if fail: sys.exit(1)
print("Phase 8 static checks pass. Godot parsing and Android checks still required.")
