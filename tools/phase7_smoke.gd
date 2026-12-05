extends SceneTree
## Run in Godot 4.x: godot --headless --path PROJECT_DIR --script res://tools/phase7_smoke.gd
## Does not modify local save. Exercises pool state and main scene wiring.
const MAIN = preload("res://scenes/main.tscn")
var failure_count: int = 0

func _initialize() -> void:
	call_deferred("_run_checks")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failure_count += 1
		push_error("PHASE7 FAIL: " + message)

func _run_checks() -> void:
	var game = MAIN.instantiate()
	root.add_child(game)
	await process_frame
	_check(game.projectile_pool.size() >= 50, "projectile prewarm")
	_check(game.effect_pool.size() >= 10, "effect prewarm")
	# The next acquired node must be reused and fully reinitialized.
	var laser = game._acquire_projectile()
	laser.configure(false, "laser", Vector2.UP * 800, 2)
	_check(laser.pierce == 3, "laser pierce")
	laser.hit_ids[56789] = true
	laser.life = 0.2
	game._recycle_projectile(laser)
	var shot = game._acquire_projectile()
	_check(shot == laser, "projectile recycled")
	shot.configure(true, "hostile", Vector2.DOWN * 150, 1)
	_check(shot.pierce == 0 and shot.life == 4.0 and shot.hit_ids.is_empty(), "recycled shot cleared")
	game._recycle_projectile(shot)
	game._burst(Vector2(200, 300), Color.CYAN, 20)
	_check(game.effects.size() == 1, "effect spawn")
	game._clear_entities()
	_check(game.effects.is_empty() and game.player_shots.is_empty(), "clear entities")
	_check(game.effect_pool.size() >= 10, "effect returned")
	game.saved["graphics_quality"] = 0
	game._apply_settings()
	_check(Engine.max_fps == 30, "battery mode fps")
	game.saved["graphics_quality"] = 1
	game._apply_settings()
	_check(Engine.max_fps == 60, "balanced mode fps")
	game.free()
	if failure_count == 0:
		print("PASS: Galaxy Defender v0.9 phase7 headless smoke checks")
	quit(0 if failure_count == 0 else 1)
