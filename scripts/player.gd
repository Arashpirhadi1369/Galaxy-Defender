extends Node2D
## Player ship, health, shield and frame-independent relative-drag controller.
const SHIP_ART = preload("res://assets/art/player.png")
const CYAN = Color("#70ecff")
const GOLD = Color("#ffcb78")
const TOP = 114.0
const BOTTOM = 744.0
const LEFT = 30.0
const RIGHT = 450.0

var target: Vector2 = Vector2(240.0, 696.0)
var controlling: bool = false
var touch_active: bool = false
var sensitivity: float = 1.0
var responsiveness: float = 25.0
var hp: int = 3
var max_hp: int = 3
var shield: int = 0
var invuln: float = 0.0
var elapsed: float = 0.0
var hit_radius: float = 15.0
var bank: float = 0.0
var muzzle_flash: float = 0.0
var impact_flash: float = 0.0
var old_position: Vector2 = Vector2(240, 696)
var ship_color: Color = Color.WHITE
var speed_multiplier: float = 1.0

func reset_ship() -> void:
	position = Vector2(240.0, 696.0)
	target = position
	controlling = false
	touch_active = false
	max_hp = 3
	hp = 3
	shield = 0
	invuln = 1.5
	elapsed = 0.0
	bank = 0.0
	muzzle_flash = 0.0
	impact_flash = 0.0
	old_position = position
	queue_redraw()

func apply_loadout(ship: Dictionary, upgrades: Dictionary) -> void:
	max_hp = int(ship["hp"]) + int(upgrades.get("hull", 0))
	hp = max_hp
	shield = mini(6, int(ship["shield"]) + int(upgrades.get("capacitor", 0)))
	speed_multiplier = float(ship["speed"]) * (1.0 + 0.08 * float(upgrades.get("engine", 0)))
	ship_color = Color(str(ship["color"]))
	queue_redraw()

func set_mouse_target(p: Vector2) -> void:
	if touch_active:
		return
	controlling = true
	target = _limit(p)

func begin_touch() -> void:
	touch_active = true
	controlling = true
	target = position # Finger-down never causes teleportation.

func drag_touch(relative_motion: Vector2) -> void:
	if touch_active:
		target = _limit(target + relative_motion.limit_length(150.0) * sensitivity)

func end_touch() -> void:
	touch_active = false
	controlling = false
	target = position

func step(dt: float) -> void:
	elapsed += dt
	muzzle_flash = maxf(0.0, muzzle_flash - dt)
	impact_flash = maxf(0.0, impact_flash - dt)
	old_position = position
	invuln = maxf(0.0, invuln - dt)
	var direction: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	direction.x += float(int(Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_A)))
	direction.y += float(int(Input.is_key_pressed(KEY_S)) - int(Input.is_key_pressed(KEY_W)))
	if direction.length_squared() > 0.0:
		position = _limit(position + direction.normalized() * 415.0 * speed_multiplier * dt)
		target = position
	elif controlling:
		position = _limit(position.lerp(target, 1.0 - exp(-responsiveness * speed_multiplier * dt)))
	var tilt: float = clampf((position.x - old_position.x) / maxf(dt, 0.001) / 410.0, -1.0, 1.0)
	bank = lerpf(bank, tilt, 1.0 - exp(-9.0 * dt))
	queue_redraw()

func trigger_muzzle() -> void:
	muzzle_flash = 0.085

func hurt(damage: int = 1) -> bool:
	if invuln > 0.0:
		return false
	impact_flash = 0.25
	if shield > 0:
		shield = maxi(0, shield - damage)
		invuln = 0.45
	else:
		hp = maxi(0, hp - damage)
		invuln = 1.5
	queue_redraw()
	return true

func _limit(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, LEFT, RIGHT), clampf(p.y, TOP, BOTTOM))

func _draw() -> void:
	if invuln > 0.0 and shield <= 0 and int(elapsed * 14.0) % 2 == 1:
		return
	var engine_flame := 10.0 + sin(elapsed * 26.0) * 5.5
	draw_circle(Vector2(0, 30 + engine_flame * 0.30), 12.0, Color(0.16, 0.63, 1.0, 0.20))
	draw_colored_polygon(PackedVector2Array([Vector2(-9, 21), Vector2(0, 42 + engine_flame), Vector2(9, 21)]), Color(0.31, 0.77, 1.0, 0.77))
	draw_colored_polygon(PackedVector2Array([Vector2(-4, 22), Vector2(0, 32 + engine_flame), Vector2(4, 22)]), Color(1.0, 0.91, 0.57, 0.85))
	# Small bank movement gives feedback without rotating hitboxes or controls.
	var lean := bank * 4.0
	draw_texture_rect(SHIP_ART, Rect2(-38.0 + lean, -40.0, 76.0, 76.0), false, ship_color)
	if muzzle_flash > 0.0:
		var opacity: float = muzzle_flash / 0.085
		draw_circle(Vector2(-10, -32), 7.0 * opacity, Color(0.53, 0.93, 1.0, opacity * 0.85))
		draw_circle(Vector2(10, -32), 7.0 * opacity, Color(0.53, 0.93, 1.0, opacity * 0.85))
	if impact_flash > 0.0:
		draw_circle(Vector2.ZERO, 31.0, Color(1.0, 0.4, 0.55, impact_flash * 0.70))
	if shield > 0:
		draw_circle(Vector2.ZERO, 35.0, Color(0.21, 0.76, 1.0, 0.075 + sin(elapsed * 5.0) * 0.025))
		draw_arc(Vector2.ZERO, 36.0, 0.0, TAU, 56, Color(0.38, 0.94, 1.0, 0.82), 2.4, true)
