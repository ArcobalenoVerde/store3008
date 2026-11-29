extends Control
# One tile of the build bar (Fallout 4 style): a small 3/4-view picture of a piece drawn from
# its PARTS, a green frame when it is the selected one, and the name above it when selected.
# Emits `picked` when tapped.

const GD := preload("res://gamedata.gd")
const GREEN := Color(0.2, 1.0, 0.5)

signal picked

var piece = ""
var selected = false
var affordable = true
var tag = ""          # small text in the top right corner, e.g. "x2"

func _ready() -> void:
    custom_minimum_size = Vector2(88, 108)
    mouse_filter = Control.MOUSE_FILTER_PASS

func _gui_input(e: InputEvent) -> void:
    if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
        picked.emit()

func _parts() -> Array:
    if GD.PARTS.has(piece):
        return GD.PARTS[piece]
    if GD.STRUCT.has(piece):
        return GD.STRUCT[piece]
    return [[GD.SIZE[piece], Vector3.ZERO, GD.COLOR[piece]]]

# Oblique projection: x to the right, y up, z towards the viewer (pieces face +Z).
func _proj(x: float, y: float, z: float) -> Vector2:
    return Vector2(x - 0.5 * z, -y + 0.35 * z)

func _draw() -> void:
    var frame = Rect2(Vector2(4, 24), Vector2(size.x - 8, size.y - 30))
    var col = GREEN if selected else Color(0.2, 1.0, 0.5, 0.35)
    draw_rect(frame, Color(0.0, 0.15, 0.05, 0.35))
    draw_rect(frame, col, false, 3.0 if selected else 1.5)
    var parts: Array = _parts().duplicate()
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
    var room = frame.size - Vector2(16, 16)
    var k = minf(room.x / maxf(span.x, 0.01), room.y / maxf(span.y, 0.01))
    var origin = frame.position + frame.size * 0.5 - (lo + span * 0.5) * k
    for f in faces:
        var pts = PackedVector2Array()
        for v in f[0]:
            pts.append(origin + v * k)
        var colr: Color = f[1]
        if not affordable:
            colr = colr.darkened(0.45)
        draw_colored_polygon(pts, colr)
    var font = ThemeDB.fallback_font
    if tag != "":
        var tw = font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
        draw_string(font, Vector2(frame.end.x - 6 - tw, frame.position.y + 18), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GREEN)
    if selected:
        var tx = size.x * 0.5
        draw_colored_polygon(PackedVector2Array([Vector2(tx - 7, 17), Vector2(tx + 7, 17), Vector2(tx, 8)]), GREEN)
