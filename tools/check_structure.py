#!/usr/bin/env python3
"""Offline structural checks (NOT a Godot parser or gameplay test)."""
from pathlib import Path
import re
import ast
ROOT=Path(__file__).resolve().parents[1]
issues=[]
resource_count=0
for src in ROOT.rglob('*'):
    if not src.is_file() or src.suffix not in {'.gd', '.tscn', '.godot'}:
        continue
    content=src.read_text(encoding='utf-8')
    for path in re.findall(r'res://([\w./-]+)',content):
        resource_count+=1
        if not (ROOT / path).is_file():
            issues.append(f'Missing resource: {src.relative_to(ROOT)} -> {path}')
    if src.suffix=='.gd':
        if not content.endswith('\n'):
            issues.append(f'Missing final newline: {src.name}')
        for n,line in enumerate(content.splitlines(),1):
            if re.match(r'\s*const\s+\w+\s*:=',line):
                issues.append(f'Illegal inferred const: {src.name}:{n}')
            indent=line[:len(line)-len(line.lstrip())]
            if ' ' in indent and '\t' in indent:
                issues.append(f'Mixed indentation in line: {src.name}:{n}')
scenes=list((ROOT/'scenes').glob('*.tscn'))
scripts=list((ROOT/'scripts').glob('*.gd'))
if len(scenes)!=7:
    issues.append(f'Expected 7 scenes, got {len(scenes)}')
if len(scripts)!=12:
    issues.append(f'Expected 12 runtime scripts, got {len(scripts)}')
wave=(ROOT/'scripts/wave_data.gd').read_text(encoding='utf-8')
if wave.count('"waves": [')!=6 or wave.count('"formation":')!=19:
    issues.append('Stage data should contain 6 stages with 18 campaign wave definitions')
if wave.count('"boss":')!=6:
    issues.append('Expected a boss at the end of each campaign stage')
# Parse the constant stage table as Python literal; the subset used here is also valid GDScript.
match=re.search(r'const STAGES = (\[.*?\])\n\nconst FORMATIONS',wave,re.S)
if not match:
    issues.append('Cannot locate STAGES definition')
else:
    try:
        levels=ast.literal_eval(match.group(1))
        known_formations={'stream','vee','flanks','sweep','column','alternating','spiral'}
        if len(levels)!=6:
            issues.append('Expected exactly six campaign stages')
        for n,level in enumerate(levels,1):
            if not 1<=level.get('boss',-1)<=3:
                issues.append(f'Stage {n}: boss archetype must be 1–3')
            if len(level.get('waves',[]))!=3:
                issues.append(f'Stage {n}: three campaign waves required')
            for m,w in enumerate(level.get('waves',[]),1):
                if w.get('formation') not in known_formations:
                    issues.append(f'Stage {n}/{m}: unknown formation')
                if w.get('seconds',0)<=0 or w.get('interval',0)<=0:
                    issues.append(f'Stage {n}/{m}: invalid duration/interval')
                if not w.get('kinds') or any(not isinstance(k,int) or k<0 or k>9 for k in w['kinds']):
                    issues.append(f'Stage {n}/{m}: invalid enemy kind')
    except Exception as ex:
        issues.append(f'Invalid stages data: {ex}')
if 'static func endless_wave' not in wave:
    issues.append('Missing infinite wave generation')
ui=(ROOT/'scripts/ui.gd').read_text(encoding='utf-8')
game=(ROOT/'scripts/game.gd').read_text(encoding='utf-8')
for function in ['_start_endless','_start_campaign_stage','_advance_after_wave','_spawn_formation','_spawn_boss']:
    if f'func {function}(' not in game:
        issues.append(f'Missing core function {function}')
for function in ['show_stage_select', 'show_result', 'update_hud']:
    if f'func {function}(' not in ui:
        issues.append(f'Missing UI function {function}')
for signal in ['endless_requested','stage_select_requested','stage_requested']:
    if f'signal {signal}' not in ui or f'ui.{signal}.connect(' not in game:
        issues.append(f'Unwired UI signal {signal}')
# Phase 5 asset validation (file existence is already validated via res:// refs).
from PIL import Image
import wave, os
art = ROOT / 'assets' / 'art'
audio = ROOT / 'assets' / 'audio'
for i in range(10):
    if not (art / f'enemy_{i}.png').is_file():
        issues.append(f'Missing enemy texture {i}')
for i in range(1, 4):
    if not (art / f'boss_{i}.png').is_file():
        issues.append(f'Missing boss texture {i}')
for png in art.glob('*.png'):
    try:
        im = Image.open(png); im.verify()
    except Exception as e:
        issues.append(f'Invalid PNG {png.name}: {e}')
for wav in audio.glob('*.wav'):
    try:
        with wave.open(str(wav)) as audio_file:
            if audio_file.getnframes() < 100 or audio_file.getframerate() < 8000:
                issues.append(f'Invalid WAV stream: {wav.name}')
    except Exception as e:
        issues.append(f'Invalid WAV {wav.name}: {e}')
if not (audio/'theme.ogg').is_file():
    issues.append('Missing ambient loop theme.ogg')
if 'const AudioManager = preload(' not in game:
    issues.append('AudioManager not wired into game')
if 'func show_settings(' not in ui or 'music_enabled' not in ui:
    issues.append('Audio settings UI missing')
# Phase 5 asset validation (file existence is already validated via res:// refs).
from PIL import Image
import wave, os
art = ROOT / 'assets' / 'art'
audio = ROOT / 'assets' / 'audio'
for i in range(10):
    if not (art / f'enemy_{i}.png').is_file():
        issues.append(f'Missing enemy texture {i}')
for i in range(1, 4):
    if not (art / f'boss_{i}.png').is_file():
        issues.append(f'Missing boss texture {i}')
for png in art.glob('*.png'):
    try:
        im = Image.open(png); im.verify()
    except Exception as e:
        issues.append(f'Invalid PNG {png.name}: {e}')
for wav in audio.glob('*.wav'):
    try:
        with wave.open(str(wav)) as audio_file:
            if audio_file.getnframes() < 100 or audio_file.getframerate() < 8000:
                issues.append(f'Invalid WAV stream: {wav.name}')
    except Exception as e:
        issues.append(f'Invalid WAV {wav.name}: {e}')
if not (audio/'theme.ogg').is_file():
    issues.append('Missing ambient loop theme.ogg')
if 'const AudioManager = preload(' not in game:
    issues.append('AudioManager not wired into game')
if 'func show_settings(' not in ui or 'music_enabled' not in ui:
    issues.append('Audio settings UI missing')
if issues:
    raise SystemExit('\n'.join(issues))
print(f'PASS: {len(scenes)} scenes, {len(scripts)} game scripts, {resource_count} local resource references, phase-4 data, phase-5 assets, and phase-6 modules validated.')
print('LIMITATION: This is not a Godot syntax check or Android runtime test.')
