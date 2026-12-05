#!/usr/bin/env python3
"""Offline schema/economy checks. Not a substitute for executing Godot."""
from pathlib import Path
import ast,re
root=Path(__file__).resolve().parents[1]
s=(root/'scripts'/'progression.gd').read_text(encoding='utf8')

def get_constant(name):
    m=re.search(r'^const '+re.escape(name)+r'\s*=\s*(\[.*?\]|\{.*?\})\n(?=const|\nstatic func)',s,re.M|re.S)
    if not m:
        raise AssertionError('Cannot parse '+name)
    return ast.literal_eval(m.group(1))

ships=get_constant('SHIPS'); ups=get_constant('UPGRADES'); achievements=get_constant('ACHIEVEMENTS')
assert len(ships)==4 and len({x['id'] for x in ships})==4
assert ships[0]['id']=='scout' and ships[0]['cost']==0
assert all(x['hp']>=1 and x['speed']>0 and x['shield']>=0 and x['cost']>=0 for x in ships)
assert len(ups)==4 and len({x['id'] for x in ups})==4
assert all(x['max']>0 and x['base']>0 and x['step']>0 for x in ups)
assert len(achievements)==10 and len({x['id'] for x in achievements})==10
assert all(x['goal']>0 and x['reward']>0 for x in achievements)

game=(root/'scripts'/'game.gd').read_text(encoding='utf8')
ui=(root/'scripts'/'ui.gd').read_text(encoding='utf8')
save=(root/'scripts'/'save_data.gd').read_text(encoding='utf8')
for signal,callback in [('hangar_requested','_show_hangar'),('ship_requested','_choose_ship'),('upgrades_requested','_show_upgrades'),('upgrade_requested','_purchase_upgrade'),('achievements_requested','_show_achievements'),('statistics_requested','_show_statistics')]:
    assert 'signal '+signal in ui and 'ui.'+signal+'.connect('+callback+')' in game,(signal,callback)
for name in ['show_hangar','show_upgrades','show_achievements','show_statistics']:
    assert 'func '+name+'(' in ui
for key in ['wallet','owned_ships','selected_ship','upgrades','achievements','stats']:
    assert 'result["'+key+'"]' in save and 'saved["'+key+'"]' in game,key
assert 'func apply_loadout' in (root/'scripts/player.gd').read_text(encoding='utf8')
assert 'debug_assisted' in game and 'func _checkpoint_progress' in game
assert 'func _grant_achievements' in game
print(f'PASS: {len(ships)} ship presets, {len(ups)} equipment trees, {len(achievements)} achievements, 6 wired UI signals and persistence fields.')
print('LIMITATION: static schema and integration checks only. Run Godot parser and Android tests on a device.')
