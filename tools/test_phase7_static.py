#!/usr/bin/env python3
"""Structural regression guards for phase 7. Not a Godot compiler / device benchmark."""
from pathlib import Path
import re, sys
root=Path(__file__).resolve().parents[1]
def read(p): return (root/p).read_text(encoding='utf-8')
issues=[]
project=read('project.godot'); game=read('scripts/game.gd'); ui=read('scripts/ui.gd')
proj=read('scripts/projectile.gd'); fx=read('scripts/effect.gd'); save=read('scripts/save_data.gd')
checks={
    'version 1.0.0':'config/version="1.0.0"' in project,
    'pool shot acquire/recycle':all(f'func {f}(' in game for f in ['_acquire_projectile','_recycle_projectile']),
    'pool FX acquire/recycle':all(f'func {f}(' in game for f in ['_acquire_effect','_recycle_effect']),
    'projectile state full reset':all(v in proj.split('func configure(',1)[1].split('func step(',1)[0] for v in ['life = 4.0','pierce = 0','hit_ids.clear()','rotation = 0.0','elapsed = 0.0']),
    'in-place effect removal':'particles.remove_at(i)' in fx and 'particles.filter(' not in fx,
    'bounded pool':all(v in game for v in ['PROJECTILE_POOL_LIMIT = 180','EFFECT_POOL_LIMIT = 36']),
    'profile exposed in settings':all(v in ui for v in ['graphics_quality','BATTERY','BALANCED','QUALITY']),
    'save backwards compatible':all(v in save for v in ['graphics_quality','show_performance_stats', 'get_value("settings"']),
    'runtime profile':'Engine.max_fps = 30 if graphics_quality == 0 else 60' in game,
    'background pause':all(v in game for v in ['NOTIFICATION_APPLICATION_PAUSED','NOTIFICATION_APPLICATION_RESUMED','_checkpoint_progress()']),
    'performance HUD':'Performance.get_monitor(Performance.MEMORY_STATIC)' in game and 'OS.is_debug_build()' in game,
    'previous content preserved':all(f'func {f}(' in game for f in ['_start_endless','_start_campaign_stage','_show_hangar','_purchase_upgrade','_grant_achievements']),
    'UI balanced parentheses':ui.count('(')==ui.count(')'),
}
for name, ok in checks.items():
    if not ok: issues.append(name)
for source in root.glob('scripts/*.gd'):
    s=source.read_text()
    if '    ' in [x[:4] for x in s.splitlines() if x.startswith(' \t')]: issues.append('mixed indent: '+str(source))
    for i,line in enumerate(s.splitlines(),1):
        if line.strip().startswith('func ') and not line.rstrip().endswith(':'):
            issues.append('func syntax '+source.name+':'+str(i))
if issues:
    for issue in issues:print('FAIL:',issue)
    sys.exit(1)
print('PASS: phase 7 profiles, pooled projectile reset, effect reuse, mobile lifecycle, preserved gameplay/UI/save wiring.')
print('LIMITATION: structural assertions only; Godot parser and real-device FPS/battery tests remain necessary.')
