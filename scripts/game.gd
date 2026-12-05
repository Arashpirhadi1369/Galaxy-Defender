extends Node2D
## Galaxy Defender v1.0: final pass on controls, safe local progress and launch UX.
## Goal: Android + Web with one Godot project. No plugins, external art or server.

const PlayerScene = preload("res://scenes/player.tscn")
const EnemyScene = preload("res://scenes/enemy.tscn")
const BossScene = preload("res://scenes/boss.tscn")
const ProjectileScene = preload("res://scenes/projectile.tscn")
const PickupScene = preload("res://scenes/pickup.tscn")
const EffectScene = preload("res://scenes/effect.tscn")
const AudioManager = preload("res://scripts/audio_manager.gd")
const NEBULA = preload("res://assets/art/nebula.jpg")
const STAR_NEAR = preload("res://assets/art/stars_1.png")
const STAR_FAR = preload("res://assets/art/stars_0.png")
const SaveData = preload("res://scripts/save_data.gd")
const WaveData = preload("res://scripts/wave_data.gd")
const Progression = preload("res://scripts/progression.gd")

const W = 480.0
const H = 800.0
const WEAPON_NAMES = ["BLASTER", "TWIN CANNON", "TRIPLE SPREAD", "PIERCING LASER", "HOMING MISSILE"]
const CYAN = Color("#76eaff")
const GOLD = Color("#ffce83")
const MAGENTA = Color("#e87ba9")
const PROJECTILE_POOL_LIMIT = 180
const EFFECT_POOL_LIMIT = 36
const PROJECTILE_PREWARM = 55
const EFFECT_PREWARM = 12

enum GameMode { HOME, PLAYING, PAUSED, SETTINGS, HELP, GAME_OVER, VICTORY, HANGAR, UPGRADES, ACHIEVEMENTS, STATISTICS, ABOUT }
enum RunType { CAMPAIGN, ENDLESS, PRACTICE }

var mode: GameMode = GameMode.HOME
var run_type: RunType = RunType.CAMPAIGN
var start_stage: int = 1
var practice_boss_number: int = 1
var settings_return: GameMode = GameMode.HOME
var ui: Variant = null
var player: Variant = null
var boss: Variant = null
var enemies: Array = []
var player_shots: Array = []
var enemy_shots: Array = []
var pickups: Array = []
var effects: Array = []
var stars: Array = []
var saved: Dictionary = {}
var elapsed: float = 0.0
var stage: int = 1
var stage_timer: float = 0.0
var spawn_timer: float = 0.7
var boss_started: bool = false
var wave_index: int = 0
var endless_wave_number: int = 1
var waves_cleared: int = 0
var wave_plan: Dictionary = {}
var wave_phase: String = "wave"
var wave_intro_timer: float = 0.0
var wave_cleanup_timer: float = 0.0
var formation_step: int = 0
var campaign_unlocked: int = 1
var campaign_completed: bool = false
var campaign_best: int = 0
var endless_best: int = 0
var shoot_timer: float = 0.0
var rapid_timer: float = 0.0
var weapon_index: int = 0
var weapon_power: int = 1
var score: int = 0
var best: int = 0
var active_touch_id: int = -1
var resume_countdown: float = 0.0
var hud_clock: float = 0.0
var audio: Variant = null
var camera: Camera2D = null
var shake_timer: float = 0.0
var shake_power: float = 0.0
var kill_sound_clock: float = 0.0
var wallet: int = 0
var owned_ships: Array = ["scout"]
var selected_ship: String = "scout"
var upgrades: Dictionary = {}
var achievements: Array = []
var lifetime: Dictionary = {}
var pending_credits: int = 0
var pending_time: float = 0.0
var debug_assisted: bool = false
var session_active: bool = false
var last_run_reward: int = 0
var total_run_credits: int = 0
# Reuse nodes instead of hundreds of instantiate()/queue_free() calls during heavy waves.
var projectile_pool: Array = []
var effect_pool: Array = []
var graphics_quality: int = 1 # 0 battery, 1 balanced, 2 quality.
var adaptive_fx_reduction: bool = false
var perf_clock: float = 0.0
var perf_text: String = ""
var menu_redraw_clock: float = 0.0
var fx_dropped: int = 0
var peak_projectiles: int = 0
var peak_effects: int = 0

func _ready() -> void:
	randomize()
	ui = get_node("UI")
	saved = SaveData.read()
	wallet = int(saved.get("wallet", 0))
	owned_ships = saved.get("owned_ships", ["scout"])
	selected_ship = str(saved.get("selected_ship", "scout"))
	upgrades = saved.get("upgrades", Progression.default_upgrades())
	achievements = saved.get("achievements", [])
	lifetime = saved.get("stats", Progression.default_stats())
	camera = Camera2D.new()
	camera.position = Vector2(W*.5, H*.5)
	camera.enabled = true
	add_child(camera)
	audio = AudioManager.new()
	add_child(audio)
	audio.configure(saved)
	campaign_best = int(saved.get("best_campaign", saved.get("best", 0)))
	endless_best = int(saved.get("best_endless", 0))
	campaign_unlocked = clampi(int(saved.get("campaign_unlocked", 1)), 1, WaveData.stage_count())
	campaign_completed = bool(saved.get("campaign_completed", false))
	best = maxi(int(saved.get("best", 0)), maxi(campaign_best, endless_best))
	for i in range(110):
		stars.append({"p": Vector2(randf_range(0.0, W), randf_range(0.0, H)), "speed": randf_range(14.0, 100.0), "size": randf_range(0.6, 1.7)})
	player = PlayerScene.instantiate()
	add_child(player)
	player.reset_ship()
	player.visible = false
	_prewarm_pools()
	_apply_settings()
	ui.play_requested.connect(_start_run)
	ui.endless_requested.connect(_start_endless)
	ui.stage_select_requested.connect(_show_stage_select)
	ui.stage_requested.connect(_start_campaign_stage)
	ui.pause_requested.connect(_toggle_pause)
	ui.resume_requested.connect(_resume)
	ui.restart_requested.connect(_restart_run)
	ui.home_requested.connect(_show_home)
	ui.settings_requested.connect(_show_settings)
	ui.settings_back_requested.connect(_settings_back)
	ui.howto_requested.connect(_show_help)
	ui.practice_menu_requested.connect(_show_practice_select)
	ui.practice_requested.connect(_start_practice)
	ui.setting_changed.connect(_on_setting_changed)
	ui.hangar_requested.connect(_show_hangar)
	ui.ship_requested.connect(_choose_ship)
	ui.upgrades_requested.connect(_show_upgrades)
	ui.upgrade_requested.connect(_purchase_upgrade)
	ui.achievements_requested.connect(_show_achievements)
	ui.statistics_requested.connect(_show_statistics)
	ui.about_requested.connect(_show_about)
	ui.show_home(campaign_best, endless_best, campaign_unlocked, campaign_completed, wallet, str(Progression.get_ship(selected_ship)["name"]))
	# First launch shows the controls once; existing pilots keep their familiar menu.
	if int(lifetime.get("runs_started", 0)) == 0:
		_show_help()
	queue_redraw()

func _apply_settings() -> void:
	player.sensitivity = float(saved.get("touch_sensitivity", 1.0))
	player.responsiveness = float(saved.get("ship_response", 25.0))
	graphics_quality = clampi(int(saved.get("graphics_quality", 1)), 0, 2)
	# 30 FPS saves battery; 60 FPS is the consistent target for normal play.
	Engine.max_fps = 30 if graphics_quality == 0 else 60

func _on_setting_changed(key: String, value: Variant) -> void:
	if not saved.has(key):
		return
	saved[key] = value
	if key == "screen_shake_enabled" and not bool(value):
		shake_timer = 0.0
		camera.offset = Vector2.ZERO
	_apply_settings()
	if audio != null:
		audio.configure(saved)
	_save()

func _save() -> void:
	saved["wallet"] = wallet
	saved["owned_ships"] = owned_ships
	saved["selected_ship"] = selected_ship
	saved["upgrades"] = upgrades
	saved["achievements"] = achievements
	saved["stats"] = lifetime
	saved["best"] = maxi(best, int(saved.get("best", 0)))
	saved["best_campaign"] = campaign_best
	saved["best_endless"] = endless_best
	saved["campaign_unlocked"] = campaign_unlocked
	saved["campaign_completed"] = campaign_completed
	SaveData.write(saved)

func _inc_stat(key: String, amount: int = 1) -> void:
	lifetime[key] = int(lifetime.get(key, 0)) + amount

func _earn_credits(amount: int) -> void:
	if run_type != RunType.PRACTICE and not debug_assisted:
		pending_credits += maxi(0, amount)

func _achievement_value(item: Dictionary) -> int:
	if str(item["stat"]) == "campaign_completed":
		return 1 if campaign_completed else 0
	return int(lifetime.get(str(item["stat"]), 0))

func _grant_achievements() -> void:
	if debug_assisted:
		return
	for item in Progression.ACHIEVEMENTS:
		var ach_id: String = str(item["id"])
		if achievements.has(ach_id):
			continue
		if _achievement_value(item) >= int(item["goal"]):
			achievements.append(ach_id)
			var reward: int = int(item["reward"])
			wallet += reward
			_inc_stat("credits_earned", reward)
			if is_instance_valid(ui):
				ui.notify("ACHIEVEMENT: %s  +%d CR" % [str(item["name"]), reward], 2.5)

func _checkpoint_progress() -> int:
	var credited: int = 0
	if session_active:
		if pending_time > 0.0:
			_inc_stat("play_seconds", int(pending_time))
			pending_time = fposmod(pending_time, 1.0)
		if not debug_assisted and run_type != RunType.PRACTICE:
			credited = pending_credits
			wallet += credited
			total_run_credits += credited
			_inc_stat("credits_earned", credited)
		pending_credits = 0
	_grant_achievements()
	_save()
	return credited

func _show_hangar() -> void:
	mode = GameMode.HANGAR
	ui.show_hangar(wallet, owned_ships, selected_ship)

func _choose_ship(ship_id: String) -> void:
	if mode != GameMode.HANGAR:
		return
	var ship: Dictionary = Progression.get_ship(ship_id)
	if str(ship["id"]) != ship_id:
		return
	if owned_ships.has(ship_id):
		selected_ship = ship_id
	elif wallet >= int(ship["cost"]):
		wallet -= int(ship["cost"])
		owned_ships.append(ship_id)
		selected_ship = ship_id
	else:
		return
	_save()
	audio.play_sfx("ui")
	_show_hangar()

func _show_upgrades() -> void:
	mode = GameMode.UPGRADES
	ui.show_upgrades(wallet, upgrades)

func _purchase_upgrade(upgrade_id: String) -> void:
	if mode != GameMode.UPGRADES:
		return
	var level: int = int(upgrades.get(upgrade_id, -1))
	var price: int = Progression.upgrade_cost(upgrade_id, level)
	if price < 0 or wallet < price:
		return
	wallet -= price
	upgrades[upgrade_id] = level + 1
	_save()
	audio.play_sfx("pickup")
	_show_upgrades()

func _show_achievements() -> void:
	mode = GameMode.ACHIEVEMENTS
	ui.show_achievements(achievements, lifetime, campaign_completed)

func _show_statistics() -> void:
	mode = GameMode.STATISTICS
	ui.show_statistics(lifetime, wallet, campaign_best, endless_best, campaign_unlocked, owned_ships.size())

func _prewarm_pools() -> void:
	# One-time allocation when opening the game, not in the middle of a boss battle.
	for i in range(PROJECTILE_PREWARM):
		var shot = ProjectileScene.instantiate() as Node2D
		add_child(shot)
		shot.visible = false
		projectile_pool.append(shot)
	for i in range(EFFECT_PREWARM):
		var fx = EffectScene.instantiate() as Node2D
		add_child(fx)
		fx.visible = false
		effect_pool.append(fx)

func _acquire_projectile() -> Variant:
	var shot: Variant = null
	if projectile_pool.is_empty():
		shot = ProjectileScene.instantiate() as Node2D
		add_child(shot)
	else:
		shot = projectile_pool.pop_back()
	shot.visible = true
	return shot

func _recycle_projectile(shot: Variant) -> void:
	if not is_instance_valid(shot):
		return
	shot.visible = false
	shot.position = Vector2(-1000.0, -1000.0)
	if projectile_pool.size() < PROJECTILE_POOL_LIMIT:
		projectile_pool.append(shot)
	else:
		shot.queue_free()

func _acquire_effect() -> Variant:
	var fx: Variant = null
	if effect_pool.is_empty():
		fx = EffectScene.instantiate() as Node2D
		add_child(fx)
	else:
		fx = effect_pool.pop_back()
	fx.visible = true
	return fx

func _recycle_effect(fx: Variant) -> void:
	if not is_instance_valid(fx):
		return
	fx.visible = false
	if effect_pool.size() < EFFECT_POOL_LIMIT:
		effect_pool.append(fx)
	else:
		fx.queue_free()

func _clear_entities() -> void:
	for shot in player_shots:
		_recycle_projectile(shot)
	player_shots.clear()
	for shot in enemy_shots:
		_recycle_projectile(shot)
	enemy_shots.clear()
	for fx in effects:
		_recycle_effect(fx)
	effects.clear()
	for list in [enemies, pickups]:
		for node in list:
			if is_instance_valid(node):
				node.queue_free()
		list.clear()
	if boss != null and is_instance_valid(boss):
		boss.queue_free()
	boss = null

func _start_run() -> void:
	_start_campaign_stage(1)

func _start_campaign_stage(stage_number: int) -> void:
	start_stage = clampi(stage_number, 1, campaign_unlocked)
	_prepare_run(RunType.CAMPAIGN)
	if start_stage > 1:
		# Stage selection is a checkpoint, not an under-equipped new-game run.
		weapon_index = mini(4, start_stage - 1)
		player.shield = mini(6, player.shield + start_stage - 1)
	_enter_campaign_stage(start_stage)

func _start_endless() -> void:
	_prepare_run(RunType.ENDLESS)
	endless_wave_number = 1
	_begin_endless_wave()

func _prepare_run(kind: RunType) -> void:
	if session_active:
		_checkpoint_progress()
	_clear_entities()
	mode = GameMode.PLAYING
	resume_countdown = 0.0
	run_type = kind
	stage = 1
	stage_timer = 0.0
	spawn_timer = 0.75
	boss_started = false
	wave_index = 0
	waves_cleared = 0
	endless_wave_number = 1
	wave_phase = "wave"
	wave_plan = {}
	wave_intro_timer = 0.0
	wave_cleanup_timer = 0.0
	formation_step = 0
	shoot_timer = 0.15
	rapid_timer = 0.0
	weapon_index = 0
	weapon_power = 1
	score = 0
	active_touch_id = -1
	player.reset_ship()
	player.apply_loadout(Progression.get_ship(selected_ship), upgrades)
	weapon_power = 1 + int(upgrades.get("cannon", 0))
	pending_credits = 0
	pending_time = 0.0
	total_run_credits = 0
	debug_assisted = false
	fx_dropped = 0
	peak_projectiles = 0
	peak_effects = 0
	session_active = true
	_inc_stat("runs_started")
	player.visible = true
	_apply_settings()
	ui.show_playing()
	_begin_countdown(3.0)
	audio.play_sfx("ui")

func _enter_campaign_stage(stage_number: int) -> void:
	stage = clampi(stage_number, 1, WaveData.stage_count())
	wave_index = 0
	_begin_campaign_wave()
	ui.notify("STAGE %d  •  %s" % [stage, str(WaveData.get_stage(stage)["name"])], 2.3)

func _begin_campaign_wave() -> void:
	var level: Dictionary = WaveData.get_stage(stage)
	var waves: Array = level["waves"]
	wave_plan = waves[wave_index]
	_begin_wave(2.5 if wave_index == 0 else 1.7)

func _begin_endless_wave() -> void:
	lifetime["max_endless_wave"] = maxi(int(lifetime.get("max_endless_wave", 0)), endless_wave_number)
	wave_plan = WaveData.endless_wave(endless_wave_number)
	stage = int(wave_plan["difficulty"])
	_begin_wave(2.0)

func _begin_wave(intro_seconds: float) -> void:
	boss_started = false
	wave_phase = "wave"
	stage_timer = 0.0
	spawn_timer = 0.65
	formation_step = 0
	wave_intro_timer = intro_seconds
	wave_cleanup_timer = 0.0
	var caption: String = "WAVE %d/%d" % [wave_index + 1, 3]
	if run_type == RunType.ENDLESS:
		caption = "ENDLESS WAVE %d" % endless_wave_number
	ui.notify("%s  •  %s" % [caption, str(wave_plan["name"])], 2.0)

func _restart_run() -> void:
	match run_type:
		RunType.ENDLESS:
			_start_endless()
		RunType.PRACTICE:
			_start_practice(practice_boss_number)
		_:
			_start_campaign_stage(start_stage)

func _show_practice_select() -> void:
	mode = GameMode.HOME
	ui.show_practice_select()

func _show_stage_select() -> void:
	mode = GameMode.HOME
	ui.show_stage_select(campaign_unlocked)

func _start_practice(boss_number: int) -> void:
	practice_boss_number = clampi(boss_number, 1, 3)
	_prepare_run(RunType.PRACTICE)
	stage = practice_boss_number
	weapon_index = 3
	weapon_power = maxi(2, weapon_power)
	player.shield = maxi(3, player.shield)
	_spawn_boss()
	ui.notify("BOSS %d  •  PRACTICE" % stage, 2.0)

func _show_about() -> void:
	mode = GameMode.ABOUT
	ui.show_about()

func _begin_countdown(seconds: float) -> void:
	resume_countdown = maxf(0.0, seconds)
	ui.set_countdown(ceili(resume_countdown))

func _show_home() -> void:
	if session_active:
		_checkpoint_progress()
		session_active = false
	mode = GameMode.HOME
	resume_countdown = 0.0
	active_touch_id = -1
	player.end_touch()
	player.visible = false
	_save()
	_clear_entities()
	ui.show_home(campaign_best, endless_best, campaign_unlocked, campaign_completed, wallet, str(Progression.get_ship(selected_ship)["name"]))

func _show_settings() -> void:
	settings_return = GameMode.PAUSED if mode == GameMode.PAUSED else GameMode.HOME
	mode = GameMode.SETTINGS
	ui.show_settings(saved)

func _settings_back() -> void:
	if settings_return == GameMode.PAUSED:
		mode = GameMode.PAUSED
		ui.show_paused()
	else:
		_show_home()

func _show_help() -> void:
	mode = GameMode.HELP
	ui.show_help()

func _toggle_pause() -> void:
	if mode == GameMode.PLAYING:
		mode = GameMode.PAUSED
		resume_countdown = 0.0
		active_touch_id = -1
		player.end_touch()
		ui.show_paused()
		audio.play_sfx("ui")
	elif mode == GameMode.PAUSED:
		_resume()

func _resume() -> void:
	mode = GameMode.PLAYING
	active_touch_id = -1
	player.end_touch()
	ui.show_playing()
	_begin_countdown(2.0)
	audio.play_sfx("ui")

func _notification(what: int) -> void:
	# Godot sends these events when an Android application enters/leaves background.
	if what == NOTIFICATION_APPLICATION_PAUSED:
		if mode == GameMode.PLAYING and is_instance_valid(ui):
			_toggle_pause()
		if session_active:
			_checkpoint_progress()
		if is_instance_valid(audio):
			audio.suspend_audio()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		if is_instance_valid(audio):
			audio.resume_audio()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			_toggle_pause()
		elif event.keycode == KEY_ENTER and mode == GameMode.HOME:
			_start_run()
		elif event.keycode == KEY_F8 and mode == GameMode.HOME and OS.is_debug_build():
			# Local test utility; deliberately unavailable in release builds.
			wallet += 2500
			_save()
			ui.show_home(campaign_best, endless_best, campaign_unlocked, campaign_completed, wallet, str(Progression.get_ship(selected_ship)["name"]))
		# Developer convenience only: avoid unearned progress in Release.
		elif mode == GameMode.PLAYING and OS.is_debug_build():
			if event.keycode in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_B, KEY_N, KEY_K]:
				debug_assisted = true
			match event.keycode:
				KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
					weapon_index = event.keycode - KEY_1
					ui.notify("WEAPON: " + WEAPON_NAMES[weapon_index], 1.2)
				KEY_B:
					if not boss_started:
						_spawn_boss()
				KEY_N:
					if not boss_started and run_type != RunType.PRACTICE:
						for e in enemies.duplicate():
							_remove_enemy(e)
						for s in enemy_shots.duplicate():
							_remove_shot(s, true)
						_advance_after_wave()
				KEY_K:
					if boss != null and is_instance_valid(boss):
						_hit_boss(999999)
	if mode != GameMode.PLAYING or resume_countdown > 0.0:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if active_touch_id == -1 and event.position.y > 90.0:
				active_touch_id = event.index
				player.begin_touch()
		elif event.index == active_touch_id:
			active_touch_id = -1
			player.end_touch()
	elif event is InputEventScreenDrag:
		if event.index == active_touch_id:
			player.drag_touch(event.relative)
	elif event is InputEventMouseMotion:
		# Godot 4.7.2 needs touch-to-mouse emulation for native Android GUI controls.
		# Ignore its synthetic mouse movement on mobile: relative touch drag above
		# already controls the ship, preventing jumps on finger lift/re-touch.
		if not (OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")) and active_touch_id == -1 and event.position.y > 90.0:
			player.set_mouse_target(event.position)

func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.04)
	elapsed += dt
	if shake_timer > 0.0:
		shake_timer = maxf(0.0, shake_timer - dt)
		camera.offset = Vector2(randf_range(-shake_power, shake_power), randf_range(-shake_power, shake_power)) * minf(1.0, shake_timer * 6.0)
	else:
		camera.offset = Vector2.ZERO
	if mode == GameMode.PLAYING:
		_tick(dt)
		queue_redraw()
	else:
		# Menu background requires only a mild animated glow, not full-speed redraw.
		menu_redraw_clock += dt
		if menu_redraw_clock >= (0.12 if graphics_quality == 0 else 0.08):
			menu_redraw_clock = 0.0
			queue_redraw()
	perf_clock += delta
	if perf_clock >= 0.7:
		perf_clock = 0.0
		var current_fps: int = Engine.get_frames_per_second()
		var target_fps: int = 30 if graphics_quality == 0 else 60
		adaptive_fx_reduction = mode == GameMode.PLAYING and current_fps < (target_fps - 12)
		if bool(saved.get("show_performance_stats", false)):
			var active_shots: int = player_shots.size() + enemy_shots.size()
			var memory_note: String = "MEM N/A"
			# Godot's static-memory monitor is unavailable in Release builds.
			if OS.is_debug_build():
				var memory_mb: float = float(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576.0
				memory_note = "MEM %.0fMB" % memory_mb
			perf_text = "FPS %d  SHOTS %d  FX %d  %s" % [current_fps, active_shots, effects.size(), memory_note]
		else:
			perf_text = ""

func _tick(dt: float) -> void:
	if resume_countdown > 0.0:
		resume_countdown = maxf(0.0, resume_countdown - dt)
		ui.set_countdown(ceili(resume_countdown))
		# Freeze enemies, bullets, scoring and the player until the countdown ends.
		return
	pending_time += dt
	player.step(dt)
	kill_sound_clock = maxf(0.0, kill_sound_clock - dt)
	rapid_timer = maxf(0.0, rapid_timer - dt)
	_spawn_director(dt)
	# Backward indexing safely tolerates removal without allocating Array.duplicate().
	for i in range(enemies.size() - 1, -1, -1):
		var enemy = enemies[i]
		enemy.step(dt, player.position)
		if enemy.is_offscreen():
			_remove_enemy(enemy)
	for i in range(pickups.size() - 1, -1, -1):
		var pickup = pickups[i]
		pickup.step(dt)
		if pickup.is_outside():
			_remove_pickup(pickup)
		elif pickup.position.distance_squared_to(player.position) < (pickup.radius + 17.0) * (pickup.radius + 17.0):
			_collect_pickup(pickup)
	if boss != null and is_instance_valid(boss):
		boss.step(dt, player.position)
	_fire_player(dt)
	_step_bullets(dt)
	if mode != GameMode.PLAYING:
		return
	_player_collisions()
	for i in range(effects.size() - 1, -1, -1):
		var effect = effects[i]
		effect.step(dt)
		if effect.finished:
			effects.remove_at(i)
			_recycle_effect(effect)
	hud_clock -= dt
	if hud_clock <= 0.0:
		hud_clock = 0.10
		var label_text: String = "S%d  W%d/3" % [stage, wave_index + 1]
		if run_type == RunType.ENDLESS:
			label_text = "ENDLESS %d" % endless_wave_number
		elif run_type == RunType.PRACTICE:
			label_text = "BOSS TEST"
		var progress: float = 0.0
		if wave_plan.has("seconds") and wave_phase != "boss":
			progress = clampf(stage_timer / float(wave_plan["seconds"]), 0.0, 1.0)
		var current_best: int = endless_best if run_type == RunType.ENDLESS else campaign_best
		ui.update_hud(score, current_best, stage, player.hp, player.shield, WEAPON_NAMES[weapon_index] + (" +%d" % (weapon_power - 1) if weapon_power > 1 else ""), rapid_timer, boss, bool(saved.get("show_fps", false)), label_text, progress, perf_text if bool(saved.get("show_performance_stats", false)) else "")

func _spawn_director(dt: float) -> void:
	if boss_started or run_type == RunType.PRACTICE:
		return
	if wave_intro_timer > 0.0:
		wave_intro_timer = maxf(0.0, wave_intro_timer - dt)
		return
	if wave_phase == "cleanup":
		wave_cleanup_timer -= dt
		if enemies.is_empty() or wave_cleanup_timer <= 0.0:
			for enemy in enemies.duplicate():
				_remove_enemy(enemy)
			for shot in enemy_shots.duplicate():
				_remove_shot(shot, true)
			_advance_after_wave()
		return
	if wave_phase != "wave":
		return
	stage_timer += dt
	if stage_timer >= float(wave_plan["seconds"]):
		wave_phase = "cleanup"
		wave_cleanup_timer = 3.0
		return
	spawn_timer -= dt
	if spawn_timer <= 0.0 and enemies.size() < 22:
		_spawn_formation()
		var interval: float = float(wave_plan["interval"])
		# Later stages are tougher; spawn budget remains bounded for mobile devices.
		spawn_timer = maxf(0.60, interval / (1.0 + float(stage - 1) * 0.055))

func _spawn_formation() -> void:
	var formation: String = str(wave_plan["formation"])
	var positions: Array = []
	match formation:
		"vee":
			positions = [125.0, 240.0, 355.0]
		"flanks":
			positions = [65.0, 415.0]
		"spiral":
			var pivot: float = 240.0 + sin(float(formation_step) * 1.15) * 130.0
			positions = [pivot, 480.0 - pivot]
		"column":
			positions = [90.0 + float(formation_step % 4) * 100.0]
		"alternating":
			positions = [95.0 if formation_step % 2 == 0 else 385.0]
		"sweep":
			positions = [55.0 + float(formation_step % 8) * 52.0]
		_:
			positions = [randf_range(48.0, W - 48.0)]
	var kinds: Array = wave_plan["kinds"]
	for i in range(positions.size()):
		if enemies.size() >= 24:
			break
		var kind: int = int(kinds[(formation_step + i) % kinds.size()])
		_spawn_enemy(kind, clampf(float(positions[i]), 40.0, W - 40.0))
		# Offsets introduce a readable V rather than simultaneous overlapping shots.
		if formation == "vee":
			enemies.back().position.y -= absf(float(i - 1)) * 42.0
	formation_step += 1

func _advance_after_wave() -> void:
	waves_cleared += 1
	if run_type == RunType.ENDLESS:
		if endless_wave_number % 4 == 0:
			_spawn_boss()
		else:
			endless_wave_number += 1
			_begin_endless_wave()
		return
	var level: Dictionary = WaveData.get_stage(stage)
	var waves: Array = level["waves"]
	if wave_index + 1 < waves.size():
		wave_index += 1
		_begin_campaign_wave()
	else:
		_spawn_boss()

func _spawn_enemy(kind: int, x: float) -> void:
	var enemy = EnemyScene.instantiate()
	add_child(enemy)
	enemy.configure(kind, stage, x)
	enemy.fire_requested.connect(_on_enemy_fire)
	enemies.append(enemy)

func _spawn_boss() -> void:
	if boss_started:
		return
	boss_started = true
	wave_phase = "boss"
	for enemy in enemies.duplicate():
		_remove_enemy(enemy)
	for shot in enemy_shots.duplicate():
		_remove_shot(shot, true)
	boss = BossScene.instantiate()
	add_child(boss)
	var boss_kind: int = stage if run_type == RunType.PRACTICE else int(WaveData.get_stage(stage)["boss"])
	if run_type == RunType.ENDLESS:
		boss_kind = 1 + ((floori(float(endless_wave_number) / 4.0) - 1) % 3)
	boss.configure(boss_kind, stage)
	boss.fire_requested.connect(_on_enemy_fire)
	ui.notify("WARNING!  BOSS INCOMING", 2.4)
	audio.play_sfx("boss_warning")
	_shake(5.0, .5)

func _on_enemy_fire(at: Vector2, v: Vector2, damage: int) -> void:
	if mode != GameMode.PLAYING or enemy_shots.size() >= 320:
		return
	_spawn_shot(true, "hostile", at, v, damage)

func _spawn_shot(is_hostile: bool, kind: String, at: Vector2, v: Vector2, damage: int) -> void:
	if (enemy_shots.size() >= 320 if is_hostile else player_shots.size() >= 220):
		return
	var shot = _acquire_projectile()
	shot.position = at
	shot.configure(is_hostile, kind, v, damage)
	if is_hostile:
		enemy_shots.append(shot)
	else:
		player_shots.append(shot)
	peak_projectiles = maxi(peak_projectiles, player_shots.size() + enemy_shots.size())

func _fire_player(dt: float) -> void:
	shoot_timer -= dt
	if shoot_timer > 0.0:
		return
	var rapid: float = 0.57 if rapid_timer > 0.0 else 1.0
	var origin: Vector2 = player.position + Vector2(0, -29)
	var power: int = weapon_power
	player.trigger_muzzle()
	match weapon_index:
		0:
			_spawn_shot(false, "blaster", origin, Vector2(0, -690), power)
			shoot_timer = 0.16 * rapid
		1:
			for offset in [-12.0, 12.0]:
				_spawn_shot(false, "blaster", origin + Vector2(float(offset), 0), Vector2(0, -690), power)
			shoot_timer = 0.18 * rapid
		2:
			for angle in [-0.21, 0.0, 0.21]:
				_spawn_shot(false, "blaster", origin, Vector2.UP.rotated(float(angle)) * 710.0, power)
			shoot_timer = 0.22 * rapid
		3:
			_spawn_shot(false, "laser", origin, Vector2.UP * 870.0, power * 3)
			shoot_timer = 0.29 * rapid
		4:
			_spawn_shot(false, "missile", origin, Vector2.UP * 340.0, power * 6)
			shoot_timer = 0.55 * rapid
	if weapon_index == 3:
		audio.play_sfx("laser")
	elif weapon_index == 4:
		audio.play_sfx("missile")
	else:
		audio.play_sfx("shot")

func _nearest_target(at: Vector2) -> Vector2:
	var nearest: Vector2 = Vector2.INF
	var distance_sq: float = INF
	for enemy in enemies:
		var dist: float = at.distance_squared_to(enemy.position)
		if dist < distance_sq:
			distance_sq = dist
			nearest = enemy.position
	if boss != null and is_instance_valid(boss) and boss.entered:
		var dist: float = at.distance_squared_to(boss.position)
		if dist < distance_sq:
			nearest = boss.position
	return nearest

func _step_bullets(dt: float) -> void:
	for i in range(player_shots.size() - 1, -1, -1):
		var bullet = player_shots[i]
		bullet.step(dt, _nearest_target(bullet.position) if bullet.kind == "missile" else Vector2.INF)
		if bullet.is_outside():
			_remove_shot(bullet, false)
			continue
		var removed: bool = false
		for e_idx in range(enemies.size() - 1, -1, -1):
			var enemy = enemies[e_idx]
			if bullet.hit_ids.has(enemy.get_instance_id()):
				continue
			var collision_radius: float = bullet.radius + enemy.radius
			if bullet.position.distance_squared_to(enemy.position) <= collision_radius * collision_radius:
				if bullet.kind == "missile":
					_explode_missile(bullet.position, bullet.damage)
					removed = true
				else:
					bullet.hit_ids[enemy.get_instance_id()] = true
					_hit_enemy(enemy, bullet.damage)
					removed = bullet.pierce <= 0
					bullet.pierce -= 1
				if removed:
					_remove_shot(bullet, false)
					break
		if removed:
			continue
		if boss != null and is_instance_valid(boss) and boss.entered:
			if not bullet.hit_ids.has(boss.get_instance_id()) and bullet.position.distance_squared_to(boss.position) <= pow(bullet.radius + boss.radius, 2.0):
				if bullet.kind == "missile":
					_explode_missile(bullet.position, bullet.damage)
					_remove_shot(bullet, false)
				else:
					bullet.hit_ids[boss.get_instance_id()] = true
					_hit_boss(bullet.damage)
					if bullet.pierce <= 0:
						_remove_shot(bullet, false)
					else:
						bullet.pierce -= 1
	for i in range(enemy_shots.size() - 1, -1, -1):
		var bullet = enemy_shots[i]
		bullet.step(dt)
		if bullet.is_outside():
			_remove_shot(bullet, true)
		else:
			var hit_range: float = bullet.radius + player.hit_radius
			if bullet.position.distance_squared_to(player.position) < hit_range * hit_range:
				_remove_shot(bullet, true)
				_hurt_player()

func _explode_missile(at: Vector2, amount: int) -> void:
	_burst(at, GOLD, 18)
	_shake(2.5, 0.16)
	for enemy in enemies.duplicate():
		if is_instance_valid(enemy) and at.distance_squared_to(enemy.position) < 78.0 * 78.0:
			_hit_enemy(enemy, amount)
	if boss != null and is_instance_valid(boss) and boss.entered:
		if at.distance_squared_to(boss.position) < 135.0 * 135.0:
			_hit_boss(amount)

func _hit_enemy(enemy: Variant, amount: int) -> void:
	if not is_instance_valid(enemy):
		return
	if enemy.take_damage(amount):
		var at: Vector2 = enemy.position
		var kind: int = enemy.kind
		var points: int = enemy.points
		_burst(at, GOLD, 15)
		if kill_sound_clock <= 0.0:
			audio.play_sfx("explode")
			kill_sound_clock = .11
		_add_score(points)
		_inc_stat("kills")
		_earn_credits(maxi(2, int(points / 35)))
		_remove_enemy(enemy)
		if kind == 6 and not boss_started:
			for offset in [-22.0, 22.0]:
				_spawn_enemy(0, clampf(at.x + float(offset), 35.0, 445.0))
				var child = enemies.back()
				child.position = at + Vector2(float(offset), 0)
				child.base_x = child.position.x
		if randf() < 0.20:
			_spawn_pickup(at)
	else:
		_burst(enemy.position, CYAN, 3)

func _hit_boss(amount: int) -> void:
	if boss == null or not is_instance_valid(boss):
		return
	if boss.take_damage(amount):
		var at: Vector2 = boss.position
		_burst(at, MAGENTA, 55)
		_shake(9.0, .6)
		audio.play_sfx("victory")
		_add_score(5000 * stage)
		_inc_stat("bosses")
		_earn_credits(90 + stage * 25)
		boss.queue_free()
		boss = null
		if run_type == RunType.PRACTICE:
			_finish_run(true)
		elif run_type == RunType.ENDLESS:
			_add_score(1000 * maxi(1, stage))
			endless_wave_number += 1
			player.invuln = 2.0
			_begin_endless_wave()
		else:
			campaign_unlocked = maxi(campaign_unlocked, mini(stage + 1, WaveData.stage_count()))
			_inc_stat("stages_cleared")
			_checkpoint_progress()
			if stage >= WaveData.stage_count():
				campaign_completed = true
				_finish_run(true)
			else:
				player.invuln = 2.2
				_enter_campaign_stage(stage + 1)
	else:
		_burst(boss.position + Vector2(randf_range(-26.0, 26.0), randf_range(-21.0, 21.0)), CYAN, 2)

func _player_collisions() -> void:
	for i in range(enemies.size() - 1, -1, -1):
		var enemy = enemies[i]
		var radius: float = enemy.radius + player.hit_radius - 3.0
		if enemy.position.distance_squared_to(player.position) < radius * radius:
			_burst(enemy.position, MAGENTA, 12)
			_remove_enemy(enemy)
			_hurt_player()
			if mode != GameMode.PLAYING:
				return
	if boss != null and is_instance_valid(boss) and boss.entered:
		if boss.position.distance_squared_to(player.position) < pow(boss.radius + player.hit_radius - 10.0, 2.0):
			_hurt_player()

func _hurt_player() -> void:
	if mode != GameMode.PLAYING:
		return
	if player.hurt(1):
		_burst(player.position, CYAN, 20)
		_shake(7.0, .28)
		audio.play_sfx("hurt")
		if player.hp <= 0:
			_finish_run(false)

func _spawn_pickup(at: Vector2) -> void:
	if pickups.size() >= 9:
		return
	var drop = PickupScene.instantiate()
	add_child(drop)
	var kind: int = [0, 0, 0, 1, 1, 2, 3].pick_random()
	drop.configure(kind)
	drop.position = at
	pickups.append(drop)

func _collect_pickup(drop: Variant) -> void:
	_inc_stat("pickups")
	var kind: int = drop.kind
	match kind:
		0:
			if weapon_index < WEAPON_NAMES.size() - 1:
				weapon_index += 1
			else:
				weapon_power = mini(5, weapon_power + 1)
			ui.notify("UPGRADE  •  " + WEAPON_NAMES[weapon_index], 1.4)
		1:
			player.shield = mini(6, player.shield + 2)
			ui.notify("SHIELD CHARGED", 1.2)
		2:
			player.hp = mini(player.max_hp, player.hp + 1)
			ui.notify("HULL REPAIRED", 1.2)
		3:
			rapid_timer = 10.0
			ui.notify("RAPID FIRE!", 1.2)
	_burst(drop.position, GOLD, 15)
	audio.play_sfx("pickup")
	_remove_pickup(drop)

func _remove_enemy(enemy: Variant) -> void:
	if enemies.has(enemy):
		enemies.erase(enemy)
	if is_instance_valid(enemy):
		enemy.queue_free()

func _remove_shot(shot: Variant, hostile: bool) -> void:
	if hostile:
		enemy_shots.erase(shot)
	else:
		player_shots.erase(shot)
	_recycle_projectile(shot)

func _remove_pickup(drop: Variant) -> void:
	pickups.erase(drop)
	if is_instance_valid(drop):
		drop.queue_free()

func _burst(at: Vector2, color: Color, amount: int) -> void:
	var max_fx: int = 24 if graphics_quality == 0 else (48 if graphics_quality == 1 else 80)
	if effects.size() >= max_fx:
		fx_dropped += 1
		return
	# Gameplay damage is untouched; only decorative particle count changes.
	var adjusted: int = amount
	if graphics_quality == 0:
		adjusted = mini(amount, 8)
	elif graphics_quality == 1:
		adjusted = mini(amount, 24)
	if adaptive_fx_reduction:
		adjusted = mini(adjusted, 6)
	if not bool(saved.get("screen_shake_enabled", true)):
		adjusted = mini(adjusted, 14)
	var fx = _acquire_effect()
	fx.configure(at, color, adjusted)
	effects.append(fx)
	peak_effects = maxi(peak_effects, effects.size())

func _shake(power: float, duration: float) -> void:
	if not bool(saved.get("screen_shake_enabled", true)):
		return
	shake_power = maxf(shake_power, power)
	shake_timer = maxf(shake_timer, duration)

func _add_score(amount: int) -> void:
	score += amount
	if run_type == RunType.CAMPAIGN:
		campaign_best = maxi(campaign_best, score)
	elif run_type == RunType.ENDLESS:
		endless_best = maxi(endless_best, score)
	best = maxi(best, maxi(campaign_best, endless_best))

func _finish_run(won: bool) -> void:
	if won and run_type != RunType.PRACTICE:
		_inc_stat("missions_won")
	_checkpoint_progress()
	last_run_reward = total_run_credits
	session_active = false
	mode = GameMode.VICTORY if won else GameMode.GAME_OVER
	active_touch_id = -1
	player.end_touch()
	player.visible = false
	var result_best: int = campaign_best
	var label_text: String = "CAMPAIGN"
	var summary: String = "STAGE %d / %d" % [stage, WaveData.stage_count()]
	if run_type == RunType.ENDLESS:
		result_best = endless_best
		label_text = "ENDLESS"
		summary = "REACHED WAVE %d" % endless_wave_number
	elif run_type == RunType.PRACTICE:
		label_text = "BOSS PRACTICE"
		summary = "BOSS %d" % stage
	ui.show_result(won, score, result_best, label_text, summary, last_run_reward, wallet)

func _draw() -> void:
	# Two separately scrolling star layers over a baked nebula are inexpensive on mobile.
	draw_texture_rect(NEBULA, Rect2(0.0, 0.0, W, H), false)
	var far_offset: float = fposmod(elapsed * 16.0, H)
	var near_offset: float = fposmod(elapsed * 48.0, H)
	draw_texture_rect(STAR_FAR, Rect2(0, far_offset-H, W, H), false, Color(1,1,1,.60))
	draw_texture_rect(STAR_FAR, Rect2(0, far_offset, W, H), false, Color(1,1,1,.60))
	if graphics_quality > 0:
		draw_texture_rect(STAR_NEAR, Rect2(0, near_offset-H, W, H), false, Color(1,1,1,.86))
		draw_texture_rect(STAR_NEAR, Rect2(0, near_offset, W, H), false, Color(1,1,1,.86))
	if mode != GameMode.PLAYING:
		var center := Vector2(240, 125)
		draw_arc(center, 66, elapsed*.10, elapsed*.10+TAU*.95, 64, Color(.24,.76,.94,.26), 2.0)
