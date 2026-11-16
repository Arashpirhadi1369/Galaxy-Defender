extends Node2D
## Galaxy Defender - playable Godot 4 prototype.
## Original vector-rendered visuals. No external assets, addons or backend required.
## Mouse: move pointer. Touch: drag finger (ship stays ~70px above finger).
## Keyboard: arrows / WASD; P or Escape pauses; Enter starts/restarts.

const GAME_WIDTH: float = 480.0
const GAME_HEIGHT: float = 800.0
const CYAN: Color = Color("#70ecff")
const YELLOW: Color = Color("#ffcb78")
const PINK: Color = Color("#ff7cae")
const PURPLE: Color = Color("#c58eff")

enum Mode { MENU, PLAYING, PAUSED, FINISHED }
var mode: Mode = Mode.MENU
var player_pos: Vector2 = Vector2(240, 690)
var player_target: Vector2 = Vector2(240, 690)
var pointer_enabled: bool = false
var is_touch: bool = false
var lives: int = 3
var score: int = 0
var best: int = 0
var wave: int = 1
var wave_time: float = 0.0
var spawn_clock: float = 0.7
var fire_clock: float = 0.0
var invuln: float = 0.0
var t: float = 0.0
var boss: Dictionary = {}
var shots: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var hostile_shots: Array[Dictionary] = []
var sparks: Array[Dictionary] = []
var stars: Array[Dictionary] = []

func _ready() -> void:
	randomize()
	for i in range(105):
		stars.append({"x": randf_range(0.0, GAME_WIDTH), "y": randf_range(0.0, GAME_HEIGHT), "speed": randf_range(18.0, 100.0), "r": randf_range(0.5, 1.7)})
	best = _load_best()
	queue_redraw()

func _load_best() -> int:
	var cfg := ConfigFile.new()
	if cfg.load("user://galaxy_defender.cfg") == OK:
		return int(cfg.get_value("stats", "best", 0))
	return 0

func _save_best() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("stats", "best", best)
	cfg.save("user://galaxy_defender.cfg")

func _start() -> void:
	mode = Mode.PLAYING
	player_pos = Vector2(240.0, 690.0)
	player_target = player_pos
	pointer_enabled = false
	lives = 3
	score = 0
	wave = 1
	wave_time = 0.0
	spawn_clock = 0.6
	fire_clock = 0.0
	invuln = 1.5
	boss.clear()
	shots.clear()
	enemies.clear()
	hostile_shots.clear()
	sparks.clear()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER and (mode == Mode.MENU or mode == Mode.FINISHED):
			_start()
		if event.keycode == KEY_P or event.keycode == KEY_ESCAPE:
			if mode == Mode.PLAYING:
				mode = Mode.PAUSED
			elif mode == Mode.PAUSED:
				mode = Mode.PLAYING
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if mode == Mode.MENU or mode == Mode.FINISHED:
			_start()
		elif mode == Mode.PAUSED:
			mode = Mode.PLAYING
	if event is InputEventMouseMotion and mode == Mode.PLAYING and not is_touch:
		pointer_enabled = true
		player_target = event.position
	if event is InputEventScreenTouch:
		if event.pressed:
			is_touch = true
			if mode == Mode.MENU or mode == Mode.FINISHED:
				_start()
			elif mode == Mode.PAUSED:
				mode = Mode.PLAYING
			pointer_enabled = true
			player_target = event.position + Vector2(0.0, -70.0)
		else:
			is_touch = false
	if event is InputEventScreenDrag and mode == Mode.PLAYING:
		is_touch = true
		pointer_enabled = true
		player_target = event.position + Vector2(0.0, -70.0)
	player_target.x = clampf(player_target.x, 23.0, GAME_WIDTH - 23.0)
	player_target.y = clampf(player_target.y, 120.0, GAME_HEIGHT - 54.0)

func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.04)
	t += dt
	if mode == Mode.PLAYING:
		_update_game(dt)
	queue_redraw()

func _update_game(dt: float) -> void:
	wave_time += dt
	invuln = maxf(0.0, invuln - dt)
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	direction.x += float(int(Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_A)))
	direction.y += float(int(Input.is_key_pressed(KEY_S)) - int(Input.is_key_pressed(KEY_W)))
	if direction.length_squared() > 0.0:
		player_pos += direction.normalized() * 420.0 * dt
		player_target = player_pos
	elif pointer_enabled:
		player_pos = player_pos.lerp(player_target, 1.0 - exp(-17.0 * dt))
	player_pos.x = clampf(player_pos.x, 23.0, GAME_WIDTH - 23.0)
	player_pos.y = clampf(player_pos.y, 120.0, GAME_HEIGHT - 54.0)

	fire_clock -= dt
	if fire_clock <= 0.0:
		shots.append({"p": player_pos + Vector2(0.0, -25.0), "speed": 630.0})
		fire_clock = 0.14

	if wave < 4:
		spawn_clock -= dt
		if spawn_clock <= 0.0:
			_spawn_enemy()
			spawn_clock = randf_range(0.43, 0.82) * (1.0 - float(wave - 1) * 0.11)
		if wave_time > 23.0:
			wave += 1
			wave_time = 0.0
			if wave == 4:
				_spawn_boss()

	for i in range(enemies.size() - 1, -1, -1):
		var enemy: Dictionary = enemies[i]
		enemy["age"] += dt
		var ep: Vector2 = enemy["p"]
		ep.y += float(enemy["speed"]) * dt
		ep.x = float(enemy["base_x"]) + sin(float(enemy["age"]) * 2.3 + float(enemy["phase"])) * float(enemy["sway"])
		enemy["p"] = ep
		enemy["fire"] -= dt
		if enemy["type"] == 2 and float(enemy["fire"]) <= 0.0 and ep.y < 500.0:
			_shoot_at_player(ep)
			enemy["fire"] = randf_range(1.1, 2.3)
		if ep.y > GAME_HEIGHT + 35.0:
			enemies.remove_at(i)
		elif ep.distance_squared_to(player_pos) < pow(17.0 + float(enemy["radius"]) - 3.0, 2.0):
			_spawn_sparks(ep, PINK, 12)
			enemies.remove_at(i)
			_damage_player()

	if not boss.is_empty():
		boss["age"] += dt
		var bp: Vector2 = boss["p"]
		bp.y = lerpf(bp.y, 150.0, minf(1.0, dt * 1.6))
		bp.x = 240.0 + sin(float(boss["age"]) * 0.8) * 105.0
		boss["p"] = bp
		boss["fire"] -= dt
		if float(boss["fire"]) <= 0.0 and bp.y > 110.0:
			for angle in [-0.42, 0.0, 0.42]:
				_shoot_at_player(bp + Vector2(0.0, 30.0), angle)
			boss["fire"] = 0.85 if float(boss["hp"]) > 65.0 else 0.50

	for i in range(shots.size() - 1, -1, -1):
		var shot: Dictionary = shots[i]
		var sp: Vector2 = shot["p"]
		sp.y -= float(shot["speed"]) * dt
		shot["p"] = sp
		if sp.y < -15.0:
			shots.remove_at(i)
			continue
		var destroyed := false
		if not boss.is_empty():
			var bp: Vector2 = boss["p"]
			if sp.distance_squared_to(bp) < 60.0 * 60.0:
				boss["hp"] -= 1
				_spawn_sparks(sp, PURPLE, 3)
				destroyed = true
				if int(boss["hp"]) <= 0:
					_spawn_sparks(bp, PURPLE, 65)
					_add_score(5000)
					boss.clear()
					mode = Mode.FINISHED
		if not destroyed:
			for j in range(enemies.size() - 1, -1, -1):
				var e: Dictionary = enemies[j]
				var ep: Vector2 = e["p"]
				if sp.distance_squared_to(ep) < pow(float(e["radius"]) + 5.0, 2.0):
					e["hp"] -= 1
					destroyed = true
					_spawn_sparks(sp, CYAN, 4)
					if int(e["hp"]) <= 0:
						_add_score(int(e["value"]))
						_spawn_sparks(ep, YELLOW, 14)
						enemies.remove_at(j)
					break
		if destroyed:
			shots.remove_at(i)

	for i in range(hostile_shots.size() - 1, -1, -1):
		var bullet: Dictionary = hostile_shots[i]
		var point: Vector2 = bullet["p"]
		point += Vector2(bullet["v"]) * dt
		bullet["p"] = point
		if point.y > GAME_HEIGHT + 20.0 or point.x < -20.0 or point.x > GAME_WIDTH + 20.0:
			hostile_shots.remove_at(i)
		elif point.distance_squared_to(player_pos) < 19.0 * 19.0:
			hostile_shots.remove_at(i)
			_damage_player()

	for i in range(sparks.size() - 1, -1, -1):
		var spark: Dictionary = sparks[i]
		spark["p"] = Vector2(spark["p"]) + Vector2(spark["v"]) * dt
		spark["life"] -= dt
		if float(spark["life"]) <= 0.0:
			sparks.remove_at(i)

func _spawn_enemy() -> void:
	var kind := randi_range(0, min(2, wave))
	var x := randf_range(35.0, GAME_WIDTH - 35.0)
	enemies.append({"p": Vector2(x, -30.0), "base_x": x, "type": kind,
		"speed": [168.0, 126.0, 98.0][kind] + float(wave - 1) * 13.0,
		"radius": [15.0, 20.0, 23.0][kind], "hp": [2, 3, 5][kind],
		"value": [70, 110, 180][kind], "age": 0.0,
		"phase": randf_range(0.0, TAU), "sway": [20.0, 68.0, 18.0][kind], "fire": randf_range(1.0, 2.0)})

func _spawn_boss() -> void:
	enemies.clear()
	hostile_shots.clear()
	boss = {"p": Vector2(240.0, -90.0), "hp": 180, "max_hp": 180, "fire": 1.0, "age": 0.0}

func _shoot_at_player(at: Vector2, a: float = 0.0) -> void:
	var velocity := (player_pos - at).normalized().rotated(a) * 185.0
	hostile_shots.append({"p": at, "v": velocity})

func _spawn_sparks(at: Vector2, color: Color, count: int) -> void:
	for i in range(count):
		var a := randf_range(0.0, TAU)
		var speed := randf_range(20.0, 175.0)
		sparks.append({"p": at, "v": Vector2(cos(a), sin(a)) * speed,
			"life": randf_range(0.16, 0.48), "color": color})
	while sparks.size() > 240:
		sparks.remove_at(0)

func _add_score(amount: int) -> void:
	score += amount
	if score > best:
		best = score
		_save_best()

func _damage_player() -> void:
	if invuln > 0.0 or mode != Mode.PLAYING:
		return
	lives -= 1
	invuln = 1.5
	_spawn_sparks(player_pos, CYAN, 30)
	if lives <= 0:
		mode = Mode.FINISHED

func _draw() -> void:
	draw_rect(Rect2(0, 0, GAME_WIDTH, GAME_HEIGHT), Color("#070e23"))
	for x in range(0, 481, 40):
		draw_line(Vector2(float(x), 0), Vector2(float(x), GAME_HEIGHT), Color(0.22, 0.49, 0.72, 0.045), 1)
	for y in range(0, 801, 40):
		draw_line(Vector2(0, float(y)), Vector2(GAME_WIDTH, float(y)), Color(0.22, 0.49, 0.72, 0.045), 1)
	for star in stars:
		var pos := Vector2(float(star["x"]), fposmod(float(star["y"]) + t * float(star["speed"]), GAME_HEIGHT))
		draw_circle(pos, float(star["r"]), Color(0.67, 0.89, 1.0, 0.55))

	for shot in shots:
		var p: Vector2 = shot["p"]
		draw_line(p + Vector2(0, 7), p + Vector2(0, -9), CYAN, 4.0, true)
	for bullet in hostile_shots:
		draw_circle(bullet["p"], 5.0, PINK)
	for enemy in enemies:
		_draw_enemy(enemy)
	if not boss.is_empty():
		_draw_boss()
	if mode == Mode.PLAYING or mode == Mode.PAUSED:
		if invuln <= 0.0 or int(t * 12.0) % 2 == 0:
			_draw_ship(player_pos)
	for spark in sparks:
		draw_circle(spark["p"], maxf(0.3, float(spark["life"]) * 6.0), spark["color"])
	_draw_hud()
	if mode == Mode.MENU:
		_draw_ship(Vector2(240.0, 613.0 + sin(t * 2.0) * 7.0))
		_draw_center_panel("GALAXY DEFENDER", "Mouse / touch to fly | Auto fire", "CLICK OR TAP TO START")
	elif mode == Mode.PAUSED:
		_draw_center_panel("PAUSED", "P / ESC to resume", "TAP TO RESUME")
	elif mode == Mode.FINISHED:
		_draw_center_panel("MISSION COMPLETE" if lives > 0 else "GAME OVER", "Score: %d | Best: %d" % [score, best], "CLICK OR TAP TO RETRY")

func _draw_ship(at: Vector2) -> void:
	var flame := 16.0 + sin(t * 24.0) * 7.0
	_polygon([at + Vector2(-7, 16), at + Vector2(0, 25 + flame), at + Vector2(7, 16)], YELLOW)
	_polygon([at + Vector2(0, -28), at + Vector2(-12, -2), at + Vector2(-30, 17),
		at + Vector2(-21, 23), at + Vector2(-8, 14), at + Vector2(0, 20),
		at + Vector2(8, 14), at + Vector2(21, 23), at + Vector2(30, 17), at + Vector2(12, -2)], Color("#247da7"))
	_polygon([at + Vector2(0, -24), at + Vector2(-6, -4), at + Vector2(-4, 13),
		at + Vector2(0, 5), at + Vector2(4, 13), at + Vector2(6, -4)], Color("#e1ffff"))
	draw_line(at + Vector2(0, -28), at + Vector2(-30, 17), CYAN, 1.8)
	draw_line(at + Vector2(0, -28), at + Vector2(30, 17), CYAN, 1.8)

func _draw_enemy(enemy: Dictionary) -> void:
	var p: Vector2 = enemy["p"]
	var k: int = enemy["type"]
	if k == 0:
		_polygon([p + Vector2(0, 20), p + Vector2(-22, -13), p + Vector2(-10, -16),
			p + Vector2(0, -6), p + Vector2(10, -16), p + Vector2(22, -13)], Color("#a83e72"))
		_polygon([p + Vector2(0, 15), p + Vector2(-7, -6), p + Vector2(7, -6)], Color("#ffc3dc"))
	elif k == 1:
		_polygon([p + Vector2(0, 22), p + Vector2(-29, -6), p + Vector2(-22, -17),
			p + Vector2(0, -12), p + Vector2(22, -17), p + Vector2(29, -6)], Color("#b56c48"))
		_polygon([p + Vector2(0, 15), p + Vector2(-7, -4), p + Vector2(7, -4)], Color("#ffedbf"))
	else:
		_polygon([p + Vector2(0, 22), p + Vector2(-23, 12), p + Vector2(-23, -12),
			p + Vector2(0, -22), p + Vector2(23, -12), p + Vector2(23, 12)], Color("#684ca2"))
		draw_rect(Rect2(p + Vector2(-6, -7), Vector2(12, 13)), PURPLE)

func _draw_boss() -> void:
	var p: Vector2 = boss["p"]
	_polygon([p + Vector2(0, -65), p + Vector2(-33, -47), p + Vector2(-76, -45),
		p + Vector2(-92, -8), p + Vector2(-61, 31), p + Vector2(-30, 26),
		p + Vector2(0, 65), p + Vector2(30, 26), p + Vector2(61, 31),
		p + Vector2(92, -8), p + Vector2(76, -45), p + Vector2(33, -47)], Color("#705092"))
	_polygon([p + Vector2(0, -45), p + Vector2(-34, -8), p + Vector2(-23, 36),
		p + Vector2(0, 48), p + Vector2(23, 36), p + Vector2(34, -8)], Color("#292752"))
	draw_circle(p, 23.0 + sin(t * 5.0) * 2.0, PINK)
	draw_circle(p, 10.0, Color("#fff2ff"))
	draw_rect(Rect2(85, 99, 310, 9), Color("#391f48"))
	draw_rect(Rect2(85, 99, 310 * float(boss["hp"]) / float(boss["max_hp"]), 9), PINK)

func _polygon(points: Array, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points), color)

func _label(at: Vector2, value: String, size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0) -> void:
	draw_string(ThemeDB.fallback_font, at, value, align, width, size, color)

func _draw_hud() -> void:
	draw_rect(Rect2(0, 0, GAME_WIDTH, 78), Color(0.02, 0.05, 0.14, 0.8))
	_label(Vector2(17, 20), "SCORE", 12, CYAN)
	_label(Vector2(17, 47), str(score).pad_zeros(6), 21, Color.WHITE)
	_label(Vector2(377, 20), "BEST", 12, CYAN)
	_label(Vector2(365, 47), str(best).pad_zeros(6), 20, Color.WHITE)
	_label(Vector2(202, 24), "BOSS" if wave == 4 else "WAVE %02d" % wave, 13, CYAN)
	_label(Vector2(210, 47), "HP %d" % lives, 13, Color.WHITE)
	_label(Vector2(16, 783), "AUTO FIRE  |  DRAG / MOUSE", 11, Color("#729cb6"))

func _draw_center_panel(title: String, subtitle: String, action: String) -> void:
	draw_rect(Rect2(35, 274, 410, 230), Color(0.025, 0.07, 0.17, 0.95))
	draw_line(Vector2(35, 274), Vector2(445, 274), CYAN, 2.5)
	_label(Vector2(56, 339), title, 27, Color.WHITE)
	_label(Vector2(56, 389), subtitle, 14, Color("#a8d9ea"))
	draw_rect(Rect2(55, 416, 370, 58), Color("#24bbd6"))
	_label(Vector2(92, 452), action, 19, Color("#07182b"))
