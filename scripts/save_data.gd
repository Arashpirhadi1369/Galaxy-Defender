extends RefCounted
## Isolated save-data handling. Compatible with the v0.2 record file.
const PATH = "user://galaxy_defender.cfg"
const BACKUP_PATH = "user://galaxy_defender.cfg.bak"
const Progression = preload("res://scripts/progression.gd")

static func read() -> Dictionary:
	var config := ConfigFile.new()
	var result := {"best": 0, "best_campaign": 0, "best_endless": 0, "campaign_unlocked": 1, "campaign_completed": false, "touch_sensitivity": 1.0, "ship_response": 25.0, "show_fps": false, "show_performance_stats": false, "graphics_quality": 1, "music_enabled": true, "sfx_enabled": true, "audio_volume": 0.70, "screen_shake_enabled": true}
	result["wallet"] = 0
	result["owned_ships"] = ["scout"]
	result["selected_ship"] = "scout"
	result["upgrades"] = Progression.default_upgrades()
	result["achievements"] = []
	result["stats"] = Progression.default_stats()
	if config.load(PATH) != OK:
		# A failed write or storage interruption must not erase pilot progression.
		if config.load(BACKUP_PATH) != OK:
			return result
		push_warning("Galaxy Defender restored a previous valid save backup.")
	result["best"] = maxi(0, int(config.get_value("stats", "best", 0)))
	# The older combined record is retained as the initial campaign high score.
	result["best_campaign"] = maxi(0, int(config.get_value("stats", "best_campaign", result["best"])))
	result["best_endless"] = maxi(0, int(config.get_value("stats", "best_endless", 0)))
	result["campaign_unlocked"] = clampi(int(config.get_value("campaign", "unlocked", 1)), 1, 6)
	result["campaign_completed"] = bool(config.get_value("campaign", "completed", false))
	result["touch_sensitivity"] = clampf(float(config.get_value("settings", "touch_sensitivity", 1.0)), 0.6, 1.8)
	result["ship_response"] = clampf(float(config.get_value("settings", "ship_response", 25.0)), 10.0, 40.0)
	result["show_fps"] = bool(config.get_value("settings", "show_fps", false))
	result["show_performance_stats"] = bool(config.get_value("settings", "show_performance_stats", false))
	result["graphics_quality"] = clampi(int(config.get_value("settings", "graphics_quality", 1)), 0, 2)
	result["music_enabled"] = bool(config.get_value("audio", "music_enabled", true))
	result["sfx_enabled"] = bool(config.get_value("audio", "sfx_enabled", true))
	result["audio_volume"] = clampf(float(config.get_value("audio", "volume", .7)), 0.0, 1.0)
	result["screen_shake_enabled"] = bool(config.get_value("accessibility", "screen_shake_enabled", true))
	result["wallet"] = clampi(int(config.get_value("economy", "wallet", 0)), 0, 99999999)
	var owned: Array = ["scout"]
	var stored_ships: Variant = config.get_value("garage", "owned", [])
	if stored_ships is Array or stored_ships is PackedStringArray:
		for raw_id in stored_ships:
			var ship_id: String = str(raw_id)
			if Progression.get_ship(ship_id)["id"] == ship_id and not owned.has(ship_id):
				owned.append(ship_id)
	result["owned_ships"] = owned
	var selected: String = str(config.get_value("garage", "selected", "scout"))
	result["selected_ship"] = selected if owned.has(selected) else "scout"
	var levels: Dictionary = Progression.default_upgrades()
	for upgrade in Progression.UPGRADES:
		var key: String = str(upgrade["id"])
		levels[key] = clampi(int(config.get_value("upgrades", key, 0)), 0, int(upgrade["max"]))
	result["upgrades"] = levels
	var unlocked_achievements: Array = []
	var achievement_keys: Variant = config.get_value("achievements", "unlocked", [])
	if achievement_keys is Array or achievement_keys is PackedStringArray:
		for item in Progression.ACHIEVEMENTS:
			if achievement_keys.has(item["id"]):
				unlocked_achievements.append(item["id"])
	result["achievements"] = unlocked_achievements
	var stats: Dictionary = Progression.default_stats()
	for key in Progression.STAT_KEYS:
		stats[key] = clampi(int(config.get_value("lifetime", key, 0)), 0, 999999999)
	result["stats"] = stats
	return result

static func write(data: Dictionary) -> void:
	var config := ConfigFile.new()
	config.set_value("stats", "best", int(data.get("best", 0)))
	config.set_value("stats", "best_campaign", int(data.get("best_campaign", 0)))
	config.set_value("stats", "best_endless", int(data.get("best_endless", 0)))
	config.set_value("campaign", "unlocked", clampi(int(data.get("campaign_unlocked", 1)), 1, 6))
	config.set_value("campaign", "completed", bool(data.get("campaign_completed", false)))
	config.set_value("settings", "touch_sensitivity", float(data.get("touch_sensitivity", 1.0)))
	config.set_value("settings", "ship_response", float(data.get("ship_response", 25.0)))
	config.set_value("settings", "show_fps", bool(data.get("show_fps", false)))
	config.set_value("settings", "show_performance_stats", bool(data.get("show_performance_stats", false)))
	config.set_value("settings", "graphics_quality", clampi(int(data.get("graphics_quality", 1)), 0, 2))
	config.set_value("audio", "music_enabled", bool(data.get("music_enabled", true)))
	config.set_value("audio", "sfx_enabled", bool(data.get("sfx_enabled", true)))
	config.set_value("audio", "volume", float(data.get("audio_volume", .7)))
	config.set_value("accessibility", "screen_shake_enabled", bool(data.get("screen_shake_enabled", true)))
	config.set_value("economy", "wallet", maxi(0, int(data.get("wallet", 0))))
	config.set_value("garage", "owned", data.get("owned_ships", ["scout"]))
	config.set_value("garage", "selected", str(data.get("selected_ship", "scout")))
	var levels: Dictionary = data.get("upgrades", Progression.default_upgrades())
	for upgrade in Progression.UPGRADES:
		var key: String = str(upgrade["id"])
		config.set_value("upgrades", key, clampi(int(levels.get(key, 0)), 0, int(upgrade["max"])))
	config.set_value("achievements", "unlocked", data.get("achievements", []))
	var stats: Dictionary = data.get("stats", Progression.default_stats())
	for key in Progression.STAT_KEYS:
		config.set_value("lifetime", key, maxi(0, int(stats.get(key, 0))))
	# Preserve the previous valid save before replacing the primary file.
	# This is a recovery copy, not an atomic transaction or cloud backup.
	if FileAccess.file_exists(PATH):
		var previous := ConfigFile.new()
		if previous.load(PATH) == OK:
			var backup_error: Error = DirAccess.copy_absolute(
				ProjectSettings.globalize_path(PATH), ProjectSettings.globalize_path(BACKUP_PATH)
			)
			if backup_error != OK:
				push_warning("Could not create pilot save backup (%s)." % backup_error)
	var err := config.save(PATH)
	if err != OK:
		push_warning("Could not save Galaxy Defender settings (error %s)." % err)
