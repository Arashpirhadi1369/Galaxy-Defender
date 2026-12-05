extends Node2D
## Shared projectile scene for player/enemies. Homing missile, piercing laser shots.
const CYAN = Color("#79f2ff")
const RED = Color("#ff6b9b")
var hostile: bool = false
var kind: String = "blaster"
var velocity: Vector2 = Vector2.UP * 600.0
var damage: int = 1
var radius: float = 5.0
var pierce: int = 0
var life: float = 4.0
var hit_ids: Dictionary = {}
var elapsed: float = 0.0

func configure(is_hostile: bool, shot_kind: String, v: Vector2, power: int = 1) -> void:
	hostile = is_hostile
	kind = shot_kind
	velocity = v
	damage = power
	# Pool reuse: reset every property that the previous shot might have changed.
	life = 4.0
	elapsed = 0.0
	pierce = 0
	radius = 5.0
	rotation = 0.0
	hit_ids.clear()
	if hostile:
		radius = 6.0
	elif kind == "laser":
		radius = 9.0
		pierce = 3
	elif kind == "missile":
		radius = 8.0
		life = 4.0
	else:
		radius = 5.0

func step(dt: float, target_position: Vector2 = Vector2.INF) -> void:
	elapsed += dt
	life -= dt
	if kind == "missile" and target_position != Vector2.INF:
		var desired: Vector2 = (target_position - position).normalized() * 390.0
		velocity = velocity.lerp(desired, 1.0 - exp(-4.5 * dt))
	position += velocity * dt
	if kind == "missile":
		rotation = velocity.angle() + PI / 2.0
	queue_redraw()

func is_outside() -> bool:
	return life <= 0.0 or position.y < -50.0 or position.y > 850.0 or position.x < -60.0 or position.x > 540.0

func _draw() -> void:
	if hostile:
		var glow := 8.5 + sin(elapsed * 15.0) * 2.0
		draw_circle(Vector2.ZERO, glow, Color(1.0, 0.23, 0.52, 0.24))
		draw_circle(Vector2.ZERO, 5.2, Color("#fa4f96"))
		draw_circle(Vector2.ZERO, 2.5, Color("#fff5f8"))
		return
	match kind:
		"laser":
			draw_line(Vector2(0, 28), Vector2(0, -29), Color(0.22, 0.77, 1.0, 0.22), 19.0, true)
			draw_line(Vector2(0, 21), Vector2(0, -30), Color("#4ae5ff"), 7.0, true)
			draw_line(Vector2(0, 19), Vector2(0, -30), Color.WHITE, 2.4, true)
		"missile":
			draw_line(Vector2(0, 17), Vector2(0, 26), Color(1.0, 0.41, 0.25, 0.65), 6.0, true)
			draw_colored_polygon(PackedVector2Array([Vector2(0, -13), Vector2(-7, 8), Vector2(7, 8)]), Color("#ffcf77"))
			draw_circle(Vector2(0, 10), 3.0, Color("#fff4ba"))
		_:
			draw_line(Vector2(0, 15), Vector2(0, -15), Color(0.25, 0.78, 1.0, 0.24), 12.0, true)
			draw_line(Vector2(0, 8), Vector2(0, -13), CYAN, 4.0, true)
			draw_circle(Vector2(0, -12), 3.2, Color.WHITE)
