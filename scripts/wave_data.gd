extends RefCounted
## Galaxy Defender phase 4. Editable, data-driven stage and wave definitions.
## Scene and combat scripts remain independent of campaign contents.

const STAGES = [
	{
		"name": "FRONTIER", "boss": 1,
		"waves": [
			{"name": "FIRST CONTACT", "seconds": 13.0, "interval": 1.25, "formation": "stream", "kinds": [0, 1]},
			{"name": "WING ATTACK", "seconds": 13.0, "interval": 1.65, "formation": "vee", "kinds": [0, 1, 2]},
			{"name": "BORDER PATROL", "seconds": 14.0, "interval": 1.55, "formation": "flanks", "kinds": [0, 2, 3]}
		]
	},
	{
		"name": "SHATTERED BELT", "boss": 2,
		"waves": [
			{"name": "ROCK RUNNERS", "seconds": 13.0, "interval": 1.35, "formation": "sweep", "kinds": [1, 4, 0]},
			{"name": "ARMORED LINE", "seconds": 14.0, "interval": 1.60, "formation": "column", "kinds": [3, 5, 2]},
			{"name": "SPLIT SQUAD", "seconds": 15.0, "interval": 1.55, "formation": "flanks", "kinds": [6, 4, 5]}
		]
	},
	{
		"name": "IRON NEBULA", "boss": 3,
		"waves": [
			{"name": "DARK SNIPERS", "seconds": 14.0, "interval": 1.48, "formation": "alternating", "kinds": [7, 2, 5]},
			{"name": "SPINNING STORM", "seconds": 14.0, "interval": 1.75, "formation": "spiral", "kinds": [8, 1, 7]},
			{"name": "THE HUNT", "seconds": 15.0, "interval": 1.55, "formation": "vee", "kinds": [9, 7, 8]}
		]
	},
	{
		"name": "RIFT PASSAGE", "boss": 1,
		"waves": [
			{"name": "RIFT SWARM", "seconds": 14.0, "interval": 1.32, "formation": "flanks", "kinds": [0, 4, 6]},
			{"name": "TWIN STRIKE", "seconds": 15.0, "interval": 1.70, "formation": "vee", "kinds": [2, 7, 9]},
			{"name": "SENTINEL GUARD", "seconds": 16.0, "interval": 1.54, "formation": "column", "kinds": [3, 5, 8]}
		]
	},
	{
		"name": "BLACK SPIRAL", "boss": 2,
		"waves": [
			{"name": "GRAVITY TWIST", "seconds": 15.0, "interval": 1.73, "formation": "spiral", "kinds": [8, 6, 1]},
			{"name": "HUNTER PACK", "seconds": 15.0, "interval": 1.65, "formation": "flanks", "kinds": [9, 4, 7]},
			{"name": "MANTIS ELITE", "seconds": 16.0, "interval": 1.52, "formation": "sweep", "kinds": [5, 8, 9]}
		]
	},
	{
		"name": "FINAL HORIZON", "boss": 3,
		"waves": [
			{"name": "LAST OUTPOST", "seconds": 15.0, "interval": 1.55, "formation": "vee", "kinds": [3, 5, 7]},
			{"name": "NOVA STORM", "seconds": 16.0, "interval": 1.65, "formation": "spiral", "kinds": [6, 8, 9]},
			{"name": "FINAL ASSAULT", "seconds": 17.0, "interval": 1.50, "formation": "flanks", "kinds": [9, 8, 5, 7]}
		]
	}
]

const FORMATIONS = ["stream", "vee", "sweep", "flanks", "alternating", "spiral", "column"]
const ENDLESS_NAMES = ["OUTER PATROL", "ASTEROID STRIKE", "DARK WINGS", "VOID SWARM", "HUNTER CROSS", "NOVA RUSH"]

static func stage_count() -> int:
	return STAGES.size()

static func get_stage(stage_number: int) -> Dictionary:
	return STAGES[clampi(stage_number - 1, 0, STAGES.size() - 1)]

static func endless_wave(wave_number: int) -> Dictionary:
	var number: int = maxi(1, wave_number)
	var difficulty: int = mini(12, 1 + floori(float(number - 1) / 3.0))
	var kinds: Array = [0, 1, 2]
	if number >= 3:
		kinds.append_array([3, 4, 5])
	if number >= 6:
		kinds.append_array([6, 7])
	if number >= 9:
		kinds.append_array([8, 9])
	return {
		"name": ENDLESS_NAMES[(number - 1) % ENDLESS_NAMES.size()],
		"seconds": minf(21.0, 12.0 + float(number) * 0.35),
		"interval": maxf(0.78, 1.55 - float(number - 1) * 0.027),
		"formation": FORMATIONS[(number - 1) % FORMATIONS.size()],
		"kinds": kinds,
		"difficulty": difficulty
	}
