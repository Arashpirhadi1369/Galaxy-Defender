extends Node2D
## One reusable enemy scene: 10 behaviors, all art generated locally.
signal fire_requested(at: Vector2, velocity: Vector2, damage: int)

const SPRITES = [
	preload("res://assets/art/enemy_0.png"), preload("res://assets/art/enemy_1.png"),
	preload("res://assets/art/enemy_2.png"), preload("res://assets/art/enemy_3.png"),
	preload("res://assets/art/enemy_4.png"), preload("res://assets/art/enemy_5.png"),
	preload("res://assets/art/enemy_6.png"), preload("res://assets/art/enemy_7.png"),
	preload("res://assets/art/enemy_8.png"), preload("res://assets/art/enemy_9.png")
]
const NAMES = ["Scout", "Zigzag", "Gunner", "Tank", "Charger", "Guardian", "Splitter", "Sniper", "Spinner", "Hunter"]
const HP = [2, 3, 4, 10, 4, 8, 5, 4, 6, 7]
const SPEED = [183.0, 132.0, 104.0, 74.0, 152.0, 99.0, 109.0, 75.0, 116.0, 139.0]
const RADIUS = [15.0, 19.0, 21.0, 28.0, 19.0, 25.0, 22.0, 20.0, 22.0, 23.0]
const POINTS = [70, 105, 145, 300, 170, 235, 200, 190, 225, 260]
const COLORS = ["#e36494", "#ef995b", "#a98afa", "#9e718b", "#ec646e", "#59afc3", "#c27bdb", "#b9a964", "#7f90f0", "#f07caa"]

var kind: int = 0
var hp: int = 2
var max_hp: int = 2
var radius: float = 16.0
var points: int = 70
var base_x: float = 240.0
var speed: float = 150.0
var age: float = 0.0
var phase: float = 0.0
var shoot_clock: float = 1.0
var tint: Color = Color("#e36494")
var entered: bool = false
var hit_flash: float = 0.0

func configure(enemy_kind: int, stage: int, spawn_x: float) -> void:
	kind = clampi(enemy_kind, 0, NAMES.size() - 1)
	base_x = spawn_x
	position = Vector2(base_x, -42.0)
	hp = HP[kind] + maxi(stage - 1, 0) * (1 if kind < 4 else 2)
	max_hp = hp
	speed = SPEED[kind] + float(stage - 1) * 10.0
	radius = RADIUS[kind]
	points = POINTS[kind] * stage
	tint = Color(COLORS[kind])
	phase = randf_range(0.0, TAU)
	age = 0.0
	shoot_clock = randf_range(0.9, 2.1)
	entered = false
	hit_flash = 0.0

func step(dt: float, player_position: Vector2) -> void:
	age += dt
	hit_flash = maxf(0.0, hit_flash - dt)
	var p := position
	p.y += speed * dt
	match kind:
		0:
			p.x = base_x + sin(age * 1.9 + phase) * 17.0
		1:
			p.x = base_x + sin(age * 3.2 + phase) * 74.0
		2:
			p.x = base_x + sin(age * 1.55 + phase) * 30.0
		3:
			p.x = base_x + sin(age * 0.95 + phase) * 22.0
		4:
			p.x = move_toward(p.x, player_position.x, 86.0 * dt)
			base_x = p.x
		5:
			p.x = base_x + sin(age * 1.85 + phase) * 56.0
		6:
			p.x = base_x + sin(age * 2.5 + phase) * 42.0
		7:
			p.x = base_x + sin(age * 1.2 + phase) * 22.0
		8:
			p.x = base_x + sin(age * 4.1 + phase) * 62.0
		9:
			p.x = move_toward(p.x, player_position.x, 45.0 * dt)
			base_x = p.x
	position = p
	entered = entered or p.y >= 45.0
	shoot_clock -= dt
	if shoot_clock <= 0.0 and p.y > 20.0 and p.y < 520.0:
		_fire(player_position)
	queue_redraw()

func _fire(player_position: Vector2) -> void:
	var aim: Vector2 = (player_position - position).normalized()
	if aim.length_squared() < 0.1:
		aim = Vector2.DOWN
	match kind:
		2, 5:
			fire_requested.emit(position + Vector2(0, 18), aim * 205.0, 1)
			shoot_clock = randf_range(1.6, 2.2)
		7:
			fire_requested.emit(position + Vector2(0, 17), aim * 285.0, 1)
			shoot_clock = 1.95
		8:
			for angle in [-0.33, 0.0, 0.33]:
				fire_requested.emit(position, aim.rotated(angle) * 175.0, 1)
			shoot_clock = 2.0
		9:
			for angle in [-0.18, 0.18]:
				fire_requested.emit(position, aim.rotated(angle) * 235.0, 1)
			shoot_clock = 1.65
		_:
			shoot_clock = 2.0

func take_damage(damage: int) -> bool:
	var actual: int = damage
	if kind == 5:
		actual = maxi(1, int(ceil(float(damage) * 0.65)))
	hp -= actual
	hit_flash = 0.12
	queue_redraw()
	return hp <= 0

func is_offscreen() -> bool:
	return position.y > 842.0 or position.x < -65.0 or position.x > 545.0

func _draw() -> void:
	var span: float = radius * 3.25
	var bob: float = sin(age * 8.0 + phase) * 1.8
	draw_circle(Vector2(0, bob + 2), radius * 0.85, Color(tint.r, tint.g, tint.b, 0.12))
	draw_texture_rect(SPRITES[kind], Rect2(-span * 0.5, -span * 0.5 + bob, span, span), false)
	if hit_flash > 0.0:
		draw_circle(Vector2.ZERO, radius * 0.85, Color(1.0, 1.0, 1.0, hit_flash * 3.5))
	if kind == 3 or kind == 5:
		draw_arc(Vector2.ZERO, radius + 3.0, age * .45, age * .45 + TAU * .85, 32, Color(0.56, 0.94, 1.0, 0.70), 1.9)
	if hp < max_hp:
		draw_rect(Rect2(-radius, -radius - 15, radius * 2, 3), Color("#332b42"))
		draw_rect(Rect2(-radius, -radius - 15, radius * 2 * maxf(0.0, float(hp) / float(max_hp)), 3), Color("#85eddb"))
