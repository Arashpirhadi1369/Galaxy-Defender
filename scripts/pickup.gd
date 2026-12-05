extends Node2D
## Weapon upgrade, shield, heal or rapid-fire pickup.
const NAMES = ["WEAPON", "SHIELD", "REPAIR", "RAPID"]
const COLORS = ["#ffcb78", "#73e7ff", "#86ffb4", "#fb8bde"]
var kind: int = 0
var age: float = 0.0
var radius: float = 18.0

func configure(pickup_kind: int) -> void:
	kind = clampi(pickup_kind, 0, 3)
	age = 0.0

func step(dt: float) -> void:
	age += dt
	position.y += 95.0 * dt
	position.x += sin(age * 3.0) * 11.0 * dt
	queue_redraw()

func is_outside() -> bool:
	return position.y > 835.0

func _draw() -> void:
	var color := Color(COLORS[kind])
	var pulse := sin(age * 5.0) * 2.0
	draw_circle(Vector2.ZERO, 17.0 + pulse, Color(color.r, color.g, color.b, 0.15))
	draw_arc(Vector2.ZERO, 15.0, 0.0, TAU, 30, color, 2.4, true)
	match kind:
		0:
			draw_line(Vector2(-7, 0), Vector2(7, 0), color, 4.0)
			draw_line(Vector2(0, -7), Vector2(0, 7), color, 4.0)
		1:
			draw_arc(Vector2.ZERO, 8.0, PI, TAU * 2.0, 22, color, 3.0)
		2:
			draw_rect(Rect2(-3, -10, 6, 20), color)
			draw_rect(Rect2(-10, -3, 20, 6), color)
		3:
			draw_colored_polygon(PackedVector2Array([Vector2(2, -12), Vector2(-7, 1), Vector2(0, 1), Vector2(-3, 12), Vector2(9, -3), Vector2(2, -3)]), color)
