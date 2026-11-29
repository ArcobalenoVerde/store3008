extends Control
# One square of the bag grid (same green look as the build bar). Draws a small 3/4-view picture
# of the item or furniture from its parts, a count in the corner, and a brighter frame when
# selected. Empty slots are just a dim frame. Emits `picked` when tapped.

const GD := preload("res://gamedata.gd")
const GREEN := Color(0.2, 1.0, 0.5)

signal picked

var kind = ""        # "food", "furn", "seed" or "" for an empty slot
var key = ""         # item / furniture / fruit name
var count = 0
var selected = false
var marked = false   # e.g. the seed that Use will plant

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_PASS

func _gui_input(e: InputEvent) -> void:
    if kind != "" and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
        picked.emit()

func _parts() -> Array:
    if kind == "food" and GD.FOOD.has(key):
        return GD.FOOD[key]["parts"]
    if kind == "furn":
        if GD.PARTS.has(key):
            return GD.PARTS[key]
        return [[GD.SIZE[key], Vector3.ZERO, GD.COLOR[key]]]
    return []

# Same oblique projection as build_icon.gd: x right, y up, z towards the viewer.
func _proj(x: float, y: float, z: float) -> Vector2:
    return Vector2(x - 0.5 * z, -y + 0.35 * z)

func _draw() -> void:
    var frame = Rect2(Vector2(2, 2), size - Vector2(4, 4))
    draw_rect(frame, Color(0.0, 0.15, 0.05, 0.55) if kind != "" else Color(0.0, 0.12, 0.04, 0.3))
    var col = GREEN if selected else Color(0.2, 1.0, 0.5, 0.35 if kind != "" else 0.18)
    draw_rect(frame, col, false, 3.0 if selected else 1.5)
    if kind == "":
        return
    if kind == "seed":
        var c = frame.position + frame.size * 0.5
        draw_circle(c, frame.size.x * 0.16, Color(0.55, 0.38, 0.2))
        draw_circle(c + Vector2(-2, -2), frame.size.x * 0.07, Color(0.75, 0.58, 0.35))
    else:
        _draw_model(frame)
    var font = ThemeDB.fallback_font
    if count > 1 or kind == "seed":
        var tag = "x%d" % count
        var tw = font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
        draw_string(font, Vector2(frame.end.x - 5 - tw, frame.end.y - 6), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GREEN)
    if marked:
        draw_string(font, Vector2(frame.position.x + 5, frame.position.y + 17), "*", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, GREEN)

func _draw_model(frame: Rect2) -> void:
    var parts: Array = _parts().duplicate()
    if parts.is_empty():
        return
    parts.sort_custom(func(a, b):
        if absf(a[1].z - b[1].z) > 0.01:
            return a[1].z < b[1].z
        return a[1].y < b[1].y)
    var faces: Array = []
    var lo = Vector2(1e9, 1e9)
    var hi = Vector2(-1e9, -1e9)
    for p in parts:
        var s: Vector3 = p[0]
        if p.size() > 3 and p[3] == "cyl":
            s = Vector3(s.x, s.y, s.x)
        var c: Vector3 = p[1]
        var base: Color = p[2]
        var xa = c.x - s.x * 0.5
        var xb = c.x + s.x * 0.5
        var ya = c.y - s.y * 0.5
        var yb = c.y + s.y * 0.5
        var za = c.z - s.z * 0.5
        var zb = c.z + s.z * 0.5
        var front = PackedVector2Array([_proj(xa, yb, zb), _proj(xb, yb, zb), _proj(xb, ya, zb), _proj(xa, ya, zb)])
        var top = PackedVector2Array([_proj(xa, yb, zb), _proj(xb, yb, zb), _proj(xb, yb, za), _proj(xa, yb, za)])
        var side = PackedVector2Array([_proj(xb, yb, zb), _proj(xb, yb, za), _proj(xb, ya, za), _proj(xb, ya, zb)])
        faces.append([front, base.darkened(0.12)])
        faces.append([side, base.darkened(0.3)])
        faces.append([top, base.lightened(0.12)])
        for f in [front, top, side]:
            for v in f:
                lo = Vector2(minf(lo.x, v.x), minf(lo.y, v.y))
                hi = Vector2(maxf(hi.x, v.x), maxf(hi.y, v.y))
    var span = hi - lo
    var room = frame.size - Vector2(14, 14)
    var k = minf(room.x / maxf(span.x, 0.001), room.y / maxf(span.y, 0.001))
    var origin = frame.position + frame.size * 0.5 - (lo + span * 0.5) * k
    for f in faces:
        var pts = PackedVector2Array()
        for v in f[0]:
            pts.append(origin + v * k)
        draw_colored_polygon(pts, f[1])
