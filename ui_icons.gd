extends Control
# Small flat icon for a survival meter: "health" (heart), "hunger" (fork and knife),
# "thirst" (water drop) or "sleep" (moon). Pulses while `low` is true.

var kind = "health"
var tint = Color.WHITE
var low = false

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_d: float) -> void:
    if low:
        queue_redraw()

func set_low(v: bool) -> void:
    if v != low:
        low = v
        queue_redraw()

func _draw() -> void:
    var c = size * 0.5
    var u = minf(size.x, size.y) * 0.46
    if low:
        u *= 1.0 + 0.14 * sin(Time.get_ticks_msec() * 0.012)
    var col = tint
    if low:
        col.a = 0.65 + 0.35 * sin(Time.get_ticks_msec() * 0.012)
    match kind:
        "health":
            var pts = PackedVector2Array()
            for i in 40:
                var t = TAU * float(i) / 40.0
                var x = 16.0 * pow(sin(t), 3.0)
                var y = -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
                pts.append(c + Vector2(x, y + 1.0) / 17.0 * u)
            draw_colored_polygon(pts, col)
        "thirst":
            var pts = PackedVector2Array()
            pts.append(c + Vector2(0, -1.0) * u)
            for i in range(0, 25):
                var a = deg_to_rad(35.0 - 250.0 * float(i) / 24.0)
                pts.append(c + (Vector2(0, 0.32) + Vector2(cos(a), -sin(a)) * 0.66) * u)
            draw_colored_polygon(pts, col)
        "sleep":
            var pts = PackedVector2Array()
            for i in range(0, 31):
                var a = deg_to_rad(-45.0 - 270.0 * float(i) / 30.0)
                pts.append(c + Vector2(cos(a), sin(a)) * u)
            var r2 = 0.724
            for i in range(0, 21):
                var a = deg_to_rad(77.5 + 205.0 * float(i) / 20.0)
                pts.append(c + (Vector2(0.55, 0) + Vector2(cos(a), sin(a)) * r2) * u)
            draw_colored_polygon(pts, col)
        "hunger":
            var w = maxf(2.0, u * 0.14)
            # fork
            for fx in [-0.62, -0.38, -0.14]:
                draw_line(c + Vector2(fx, -0.95) * u, c + Vector2(fx, -0.1) * u, col, w)
            draw_line(c + Vector2(-0.62, -0.1) * u, c + Vector2(-0.14, -0.1) * u, col, w)
            draw_line(c + Vector2(-0.38, -0.1) * u, c + Vector2(-0.38, 0.95) * u, col, w * 1.3)
            # knife
            var blade = PackedVector2Array([
                c + Vector2(0.38, -0.95) * u, c + Vector2(0.72, -0.5) * u,
                c + Vector2(0.72, 0.1) * u, c + Vector2(0.38, 0.1) * u])
            draw_colored_polygon(blade, col)
            draw_line(c + Vector2(0.55, 0.1) * u, c + Vector2(0.55, 0.95) * u, col, w * 1.3)
