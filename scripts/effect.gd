extends Node2D
## Animated particles / impact bloom and shock-ring, no imported particles plugin.
var particles: Array = []
var finished: bool = false
var age: float = 0.0
var duration: float = 0.62
var color: Color = Color.WHITE
var size_factor: float = 1.0
var ring: bool = false

func configure(at: Vector2, tint: Color, count: int = 12, scale_factor: float = 1.0) -> void:
    position = at
    color = tint
    size_factor = scale_factor
    age = 0.0
    particles.clear()
    ring = count >= 12
    duration = 0.68 if count >= 24 else 0.44
    for i in range(count):
        var a := randf_range(0.0, TAU)
        var speed := randf_range(45.0, 175.0) * scale_factor
        var life := randf_range(.2, .60)
        var p_color := tint.lerp(Color.WHITE, randf_range(.08, .38))
        particles.append({"p": Vector2.ZERO, "v": Vector2(cos(a), sin(a)) * speed, "left": life, "total": life, "color": p_color, "radius": randf_range(1.2, 4.8)})
    finished = false

func step(dt: float) -> void:
    age += dt
    # In-place backwards removal avoids allocating a new array and lambda per frame.
    for i in range(particles.size() - 1, -1, -1):
        var p: Dictionary = particles[i]
        p["p"] = Vector2(p["p"]) + Vector2(p["v"]) * dt
        p["left"] = float(p["left"]) - dt
        if float(p["left"]) <= 0.0:
            particles.remove_at(i)
    finished = particles.is_empty() and age > duration
    queue_redraw()

func _draw() -> void:
    if ring and age < .38:
        var opacity: float = maxf(0.0, 1.0 - age/.38)
        var r: float = 6.0 + age * 118.0 * size_factor
        draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(color.r, color.g, color.b, opacity * .66), 2.7)
        draw_circle(Vector2.ZERO, maxf(2.0, 13.0 - age * 35.0), Color(color.r, color.g, color.b, opacity * .26))
    for p in particles:
        var ratio: float = float(p["left"]) / float(p["total"])
        var tint: Color = p["color"]
        tint.a = ratio
        var at: Vector2 = p["p"]
        var radius: float = maxf(0.5, ratio * float(p["radius"]))
        draw_circle(at, radius, tint)
        draw_line(at, at - Vector2(p["v"]) * .035, Color(tint.r, tint.g, tint.b, ratio * .42), maxf(.8, radius*.5))
