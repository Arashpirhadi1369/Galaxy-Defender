extends Node2D
## Three bosses, each with two attack phases and distinct projectile patterns.
signal fire_requested(at: Vector2, velocity: Vector2, damage: int)

const SPRITES = [preload("res://assets/art/boss_1.png"), preload("res://assets/art/boss_2.png"), preload("res://assets/art/boss_3.png")]
const NAMES = ["THE SENTINEL", "VOID MANTIS", "NOVA CORE"]
const COLORS = ["#b267bc", "#b75c8b", "#5b96df"]
const HP_LIST = [115, 185, 255]
var boss_id: int = 1
var hp: int = 115
var max_hp: int = 115
var radius: float = 65.0
var stage: int = 1
var age: float = 0.0
var fire_clock: float = 1.5
var phase: int = 1
var tint: Color = Color("#b267bc")
var pattern_step: int = 0
var entered: bool = false
var attack_cooldown_scale: float = 1.0
var hit_flash: float = 0.0

func configure(index: int, difficulty_stage: int = 1) -> void:
	boss_id = clampi(index, 1, 3)
	stage = maxi(1, difficulty_stage)
	hp = maxi(HP_LIST[boss_id - 1], 115 + (stage - 1) * 95)
	max_hp = hp
	attack_cooldown_scale = maxf(0.63, 1.0 - float(stage - 1) * 0.055)
	position = Vector2(240.0, -120.0)
	age = 0.0
	fire_clock = 1.5
	pattern_step = 0
	phase = 1
	entered = false
	tint = Color(COLORS[boss_id - 1])
	hit_flash = 0.0

func step(dt: float, player_position: Vector2) -> void:
	age += dt
	hit_flash = maxf(0.0, hit_flash - dt)
	var p := position
	p.y = lerpf(p.y, 155.0, minf(1.0, dt * 1.7))
	p.x = 240.0 + sin(age * (0.65 + boss_id * 0.09)) * (82.0 + float(boss_id) * 11.0)
	position = p
	entered = p.y > 107.0
	phase = 2 if hp <= max_hp / 2 else 1
	fire_clock -= dt
	if entered and fire_clock <= 0.0:
		_attack(player_position)
	queue_redraw()

func _attack(player_position: Vector2) -> void:
	pattern_step += 1
	var origin: Vector2 = position + Vector2(0, 32)
	var aim := (player_position - origin).normalized()
	if aim.length_squared() < 0.1:
		aim = Vector2.DOWN
	match boss_id:
		1: # Sentinel: aimed fans, then tighter fans with side cannons.
			var angles: Array = [-0.46, 0.0, 0.46] if phase == 1 else [-0.63, -0.3, 0.0, 0.3, 0.63]
			for angle in angles:
				fire_requested.emit(origin, aim.rotated(float(angle)) * (190.0 if phase == 1 else 220.0), 1)
			fire_clock = (1.05 if phase == 1 else 0.72) * attack_cooldown_scale
		2: # Mantis: alternating rotating spokes.
			var count: int = 6 if phase == 1 else 9
			var spin := float(pattern_step) * 0.31
			for i in range(count):
				var angle := spin + float(i) * TAU / float(count)
				var v := Vector2(cos(angle), sin(angle)) * (162.0 if phase == 1 else 205.0)
				fire_requested.emit(origin, v, 1)
			fire_clock = (1.10 if phase == 1 else 0.83) * attack_cooldown_scale
		3: # Nova: radial rings alternate with fast aimed beams.
			if pattern_step % 2 == 0:
				for i in range(10 if phase == 1 else 14):
					var angle := float(i) * TAU / float(10 if phase == 1 else 14) + age * 0.3
					fire_requested.emit(origin, Vector2(cos(angle), sin(angle)) * 178.0, 1)
			else:
				for angle in [-0.25, 0.0, 0.25]:
					fire_requested.emit(origin, aim.rotated(float(angle)) * (242.0 if phase == 1 else 280.0), 1)
			fire_clock = (0.88 if phase == 1 else 0.66) * attack_cooldown_scale

func take_damage(damage: int) -> bool:
	hp -= damage
	hit_flash = 0.10
	queue_redraw()
	return hp <= 0

func _draw() -> void:
	var wobble: float = sin(age * 2.2) * 2.3
	draw_circle(Vector2.ZERO, 66.0, Color(tint.r, tint.g, tint.b, .11))
	draw_texture_rect(SPRITES[boss_id - 1], Rect2(-104.0, -103.0 + wobble, 208.0, 206.0), false)
	var energy_color := Color("#ffb4df") if boss_id < 3 else Color("#92f5ff")
	var pulse: float = 17.0 + sin(age * 6.0) * 3.5
	draw_circle(Vector2(0, wobble), pulse + 9.0, Color(energy_color.r, energy_color.g, energy_color.b, 0.12))
	draw_circle(Vector2(0, wobble), pulse, Color(energy_color.r, energy_color.g, energy_color.b, 0.35))
	draw_circle(Vector2(0, wobble), 7.0, Color.WHITE)
	if phase == 2:
		draw_arc(Vector2.ZERO, 79.0, age * 1.8, age * 1.8 + TAU * .68, 48, Color(1.0, 0.43, 0.56, 0.76), 3.2)
	if hit_flash > 0.0:
		draw_circle(Vector2.ZERO, 51.0, Color(1.0, 1.0, 1.0, hit_flash * 2.4))
