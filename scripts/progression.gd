extends RefCounted
## Centralized v0.8 progression rules. Pure helpers; game.gd owns transactions.
## All prices and benefits can be tuned here without changing the UI.
const SHIPS = [
    {"id": "scout", "name": "SCOUT", "cost": 0, "hp": 3, "speed": 1.15, "shield": 0, "color": "#75efff", "detail": "Agile starter • high mobility"},
    {"id": "interceptor", "name": "INTERCEPTOR", "cost": 450, "hp": 4, "speed": 1.05, "shield": 0, "color": "#ffe18b", "detail": "Balanced fighter • +1 hull"},
    {"id": "vanguard", "name": "VANGUARD", "cost": 1100, "hp": 5, "speed": 0.87, "shield": 1, "color": "#ff8eaf", "detail": "Armored • 1 starting shield"},
    {"id": "phantom", "name": "PHANTOM", "cost": 2100, "hp": 3, "speed": 1.30, "shield": 2, "color": "#c0a1ff", "detail": "Fast • 2 starting shields"}
]
const UPGRADES = [
    {"id": "hull", "name": "HULL PLATING", "max": 3, "base": 220, "step": 220, "detail": "+1 maximum health per level"},
    {"id": "engine", "name": "ENGINE TUNING", "max": 3, "base": 180, "step": 180, "detail": "+8% movement speed per level"},
    {"id": "cannon", "name": "CANNON CORE", "max": 2, "base": 300, "step": 350, "detail": "+1 starting weapon power per level"},
    {"id": "capacitor", "name": "SHIELD CAPACITOR", "max": 3, "base": 250, "step": 240, "detail": "+1 starting shield per level"}
]
const ACHIEVEMENTS = [
    {"id": "first_blood", "name": "FIRST CONTACT", "desc": "Destroy your first enemy", "stat": "kills", "goal": 1, "reward": 50},
    {"id": "hunter", "name": "STAR HUNTER", "desc": "Destroy 100 enemies", "stat": "kills", "goal": 100, "reward": 180},
    {"id": "ace", "name": "SPACE ACE", "desc": "Destroy 500 enemies", "stat": "kills", "goal": 500, "reward": 500},
    {"id": "boss_breaker", "name": "BOSS BREAKER", "desc": "Defeat 3 bosses", "stat": "bosses", "goal": 3, "reward": 250},
    {"id": "boss_hunter", "name": "BOSS HUNTER", "desc": "Defeat 12 bosses", "stat": "bosses", "goal": 12, "reward": 600},
    {"id": "collector", "name": "COLLECTOR", "desc": "Collect 25 power-ups", "stat": "pickups", "goal": 25, "reward": 200},
    {"id": "voyager", "name": "VOYAGER", "desc": "Clear 3 campaign stages", "stat": "stages_cleared", "goal": 3, "reward": 250},
    {"id": "survivor", "name": "ENDLESS SURVIVOR", "desc": "Reach Endless wave 12", "stat": "max_endless_wave", "goal": 12, "reward": 350},
    {"id": "veteran", "name": "VETERAN", "desc": "Start 20 runs", "stat": "runs_started", "goal": 20, "reward": 220},
    {"id": "champion", "name": "GALAXY CHAMPION", "desc": "Finish the campaign", "stat": "campaign_completed", "goal": 1, "reward": 1000}
]
const STAT_KEYS = ["kills", "bosses", "pickups", "runs_started", "stages_cleared", "missions_won", "play_seconds", "max_endless_wave", "credits_earned"]

static func default_stats() -> Dictionary:
    var data: Dictionary = {}
    for key in STAT_KEYS:
        data[key] = 0
    return data

static func default_upgrades() -> Dictionary:
    return {"hull": 0, "engine": 0, "cannon": 0, "capacitor": 0}

static func get_ship(ship_id: String) -> Dictionary:
    for ship in SHIPS:
        if str(ship["id"]) == ship_id:
            return ship
    return SHIPS[0]

static func get_upgrade(upgrade_id: String) -> Dictionary:
    for upgrade in UPGRADES:
        if str(upgrade["id"]) == upgrade_id:
            return upgrade
    return {}

static func upgrade_cost(upgrade_id: String, current_level: int) -> int:
    var upgrade: Dictionary = get_upgrade(upgrade_id)
    if upgrade.is_empty() or current_level < 0 or current_level >= int(upgrade["max"]):
        return -1
    return int(upgrade["base"]) + current_level * int(upgrade["step"])
