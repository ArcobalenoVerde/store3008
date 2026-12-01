extends Control
# A square icon button in the same green-glass look as the build bar and the bag: a dark green
# tile, a green frame and a green picture. kind: "build" (hammer), "bag" (backpack),
# "run" (runner), "jump" (arrow up), "mark" (map pin) or "rotate" (circular arrow: spins the item you place).
# `active` lights it up (e.g. while running). `repeat` makes it fire again and again while it is held down.
# Emits `pressed` when clicked / tapped (Run and Jump are triggered from raw touch in main.gd).

const GREEN := Color(0.2, 1.0, 0.5)

signal pressed

var kind = "build"
var active = false : set = _set_active
var repeat = false        # hold the button to keep firing `pressed` (the rotate arrow)
var _held = false
var _hold_t = 0.0
var _rep_t = 0.0

func _set_active(v: bool) -> void:
    if v != active:
        active = v
        queue_redraw()

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_PASS
    set_process(false)

func _gui_input(e: InputEvent) -> void:
    if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
        if e.pressed:
            pressed.emit()
            var tw = create_tween()
            self_modulate = Color(1.7, 1.7, 1.7)
            tw.tween_property(self, "self_modulate", Color(1, 1, 1), 0.15)
            if repeat:
                _held = true
                _hold_t = 0.0
                _rep_t = 0.0
                set_process(true)
        else:
            _held = false

# Held down: after a short pause keep firing about 14 times a second (the item keeps spinning).
func _process(d: float) -> void:
    if not _held or not is_visible_in_tree():
        _held = false
        set_process(false)
        return
    _hold_t += d
    if _hold_t < 0.4:
        return
    _rep_t += d
    if _rep_t >= 0.07:
        _rep_t = 0.0
        pressed.emit()

func _draw() -> void:
    var frame = Rect2(Vector2(2, 2), size - Vector2(4, 4))
    draw_rect(frame, Color(0.05, 0.5, 0.2, 0.85) if active else Color(0.02, 0.28, 0.1, 0.7))
    draw_rect(frame, GREEN, false, 4.0 if active else 3.0)
    var c = size * 0.5
    var u = minf(size.x, size.y) * 0.34
    var w = maxf(3.0, u * 0.17)
    var bg = Color(0.02, 0.28, 0.1, 1.0)
    match kind:
        "build":
            # hammer: a slanted handle with a head across the top right
            var d = Vector2(0.707, -0.707)
            var p = Vector2(0.707, 0.707)
            draw_line(c + Vector2(-0.7, 0.8) * u, c + Vector2(0.35, -0.25) * u, GREEN, w * 1.5)
            var hc = c + Vector2(0.42, -0.42) * u
            draw_colored_polygon(PackedVector2Array([
                hc + p * 0.7 * u + d * 0.26 * u, hc - p * 0.7 * u + d * 0.26 * u,
                hc - p * 0.7 * u - d * 0.26 * u, hc + p * 0.7 * u - d * 0.26 * u]), GREEN)
        "bag":
            # backpack: top handle, rounded body, front pocket
            draw_arc(c + Vector2(0, -0.62) * u, 0.34 * u, PI, TAU, 16, GREEN, w)
            draw_rect(Rect2(c + Vector2(-0.7, -0.62) * u, Vector2(1.4, 1.6) * u), GREEN)
            draw_rect(Rect2(c + Vector2(-0.42, 0.18) * u, Vector2(0.84, 0.62) * u), bg)
            draw_rect(Rect2(c + Vector2(-0.42, 0.18) * u, Vector2(0.84, 0.62) * u), GREEN, false, maxf(2.0, w * 0.6))
            draw_line(c + Vector2(-0.7, -0.14) * u, c + Vector2(0.7, -0.14) * u, bg, maxf(2.0, w * 0.6))
        "run":
            # runner leaning forward, with speed lines behind
            draw_circle(c + Vector2(0.22, -0.82) * u, 0.24 * u, GREEN)
            draw_line(c + Vector2(0.12, -0.52) * u, c + Vector2(-0.12, 0.12) * u, GREEN, w * 1.4)
            draw_line(c + Vector2(0.08, -0.4) * u, c + Vector2(0.62, -0.12) * u, GREEN, w)
            draw_line(c + Vector2(0.02, -0.38) * u, c + Vector2(-0.5, -0.05) * u, GREEN, w)
            draw_line(c + Vector2(-0.12, 0.12) * u, c + Vector2(0.38, 0.4) * u, GREEN, w * 1.2)
            draw_line(c + Vector2(0.38, 0.4) * u, c + Vector2(0.24, 0.92) * u, GREEN, w * 1.2)
            draw_line(c + Vector2(-0.12, 0.12) * u, c + Vector2(-0.52, 0.5) * u, GREEN, w * 1.2)
            draw_line(c + Vector2(-0.52, 0.5) * u, c + Vector2(-0.82, 0.38) * u, GREEN, w * 1.2)
            for sy in [-0.55, -0.1, 0.35]:
                draw_line(c + Vector2(-1.0, sy) * u, c + Vector2(-0.72, sy) * u, Color(0.2, 1.0, 0.5, 0.6), maxf(2.0, w * 0.6))
        "jump":
            # arrow up over a ground line
            draw_colored_polygon(PackedVector2Array([
                c + Vector2(0, -0.95) * u, c + Vector2(0.7, -0.15) * u, c + Vector2(0.28, -0.15) * u,
                c + Vector2(0.28, 0.5) * u, c + Vector2(-0.28, 0.5) * u, c + Vector2(-0.28, -0.15) * u,
                c + Vector2(-0.7, -0.15) * u]), GREEN)
            draw_line(c + Vector2(-0.7, 0.88) * u, c + Vector2(0.7, 0.88) * u, GREEN, w)
        "rotate":
            # circular arrow (clockwise) around a little block: tap to spin the item a step, hold to keep spinning
            var r = 0.64 * u
            var a1 = deg_to_rad(200.0)
            draw_arc(c, r, deg_to_rad(-80.0), a1, 28, GREEN, w * 1.3)
            var ep = c + Vector2(cos(a1), sin(a1)) * r
            var tg = Vector2(-sin(a1), cos(a1))   # the way the arrow travels
            var nr = Vector2(cos(a1), sin(a1))    # outwards from the ring
            draw_colored_polygon(PackedVector2Array([ep + tg * 0.55 * u, ep + nr * 0.4 * u, ep - nr * 0.4 * u]), GREEN)
            draw_rect(Rect2(c - Vector2(0.2, 0.2) * u, Vector2(0.4, 0.4) * u), GREEN)
        "mark":
            # map pin: a round head with a hole, on a point
            draw_colored_polygon(PackedVector2Array([
                c + Vector2(-0.58, -0.42) * u, c + Vector2(0.58, -0.42) * u, c + Vector2(0.0, 0.98) * u]), GREEN)
            draw_circle(c + Vector2(0, -0.42) * u, 0.62 * u, GREEN)
            draw_circle(c + Vector2(0, -0.42) * u, 0.25 * u, bg)
