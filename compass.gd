extends Control
# Fallout-style compass bar: a green line with N / E / S / W (and small ticks) sliding under it as you
# turn, and your markers (house, chicken, star) above the line with the distance to each one under it.
# North is world -Z, east is +X. Shows 180 degrees, 90 either side of where you look.

const MS := preload("res://marker_shapes.gd")
const GREEN := Color(0.2, 1.0, 0.5)
const BG := Color(0.02, 0.2, 0.08, 1.0)
const HALF_FOV := 90.0   # degrees shown each side of the middle

var player: Node3D
var markers: Array = []   # [{"pos": Vector3, "kind": String}]

func _process(_d: float) -> void:
    queue_redraw()

# Which way you look, in degrees: 0 = north, 90 = east, 180 = south, 270 = west.
func heading() -> float:
    if player == null:
        return 0.0
    var f = -player.global_transform.basis.z
    return fposmod(rad_to_deg(atan2(f.x, -f.z)), 360.0)

# Bearing from you to a point, same degrees.
func bearing_to(p: Vector3) -> float:
    var d = p - player.global_position
    return fposmod(rad_to_deg(atan2(d.x, -d.z)), 360.0)

func distance_to(p: Vector3) -> float:
    var d = p - player.global_position
    d.y = 0.0
    return d.length()

func _x_for(bearing: float, head: float) -> float:
    var rel = wrapf(bearing - head, -180.0, 180.0)
    return size.x * 0.5 + rel / HALF_FOV * (size.x * 0.5 - 14.0)

# Fade out toward the two ends of the bar.
func _fade(x: float) -> float:
    var t = absf(x - size.x * 0.5) / (size.x * 0.5)
    return clampf((1.0 - t) * 4.0, 0.0, 1.0)

func _draw() -> void:
    if player == null:
        return
    var head = heading()
    var font = ThemeDB.fallback_font
    var line_y = size.y * 0.58
    # the bar with little end posts
    draw_line(Vector2(6, line_y), Vector2(size.x - 6, line_y), GREEN, 3.0)
    draw_line(Vector2(6, line_y - 9), Vector2(6, line_y + 9), GREEN, 3.0)
    draw_line(Vector2(size.x - 6, line_y - 9), Vector2(size.x - 6, line_y + 9), GREEN, 3.0)
    # ticks every 15 degrees (longer every 45)
    for a in range(0, 360, 15):
        var x = _x_for(float(a), head)
        if x < 14.0 or x > size.x - 14.0 or a % 90 == 0:
            continue
        var col = GREEN
        col.a = _fade(x) * 0.8
        var tick = 12.0 if a % 45 == 0 else 6.0
        draw_line(Vector2(x, line_y), Vector2(x, line_y + tick), col, 2.0)
    # N / E / S / W
    var letters = {"N": 0.0, "E": 90.0, "S": 180.0, "W": 270.0}
    for k in letters:
        var x = _x_for(letters[k], head)
        if x < 14.0 or x > size.x - 14.0:
            continue
        var col = GREEN
        col.a = _fade(x)
        draw_line(Vector2(x, line_y), Vector2(x, line_y + 12), col, 3.0)
        var fs = 30
        var w = font.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
        draw_string(font, Vector2(x - w * 0.5, line_y + 12 + fs * 0.9), k, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
    # markers: icon above the line, distance under the line
    for m in markers:
        var x = _x_for(bearing_to(m["pos"]), head)
        if x < 14.0 or x > size.x - 14.0:
            continue
        var a = _fade(x)
        var col = MS.ORANGE
        col.a = a
        var bgc = BG
        bgc.a = a
        MS.draw(self, m["kind"], Vector2(x, line_y - 22.0), 13.0, col, bgc)
        var txt = _dist_text(distance_to(m["pos"]))
        var fs2 = 17
        var w2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x
        draw_string(font, Vector2(x - w2 * 0.5, line_y + 20.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, col)
    # middle pointer
    var mx = size.x * 0.5
    draw_colored_polygon(PackedVector2Array([Vector2(mx - 6, 1), Vector2(mx + 6, 1), Vector2(mx, 11)]), GREEN)

static func _dist_text(m: float) -> String:
    if m >= 1000.0:
        return "%.1f km" % (m / 1000.0)
    return "%d m" % int(round(m))
