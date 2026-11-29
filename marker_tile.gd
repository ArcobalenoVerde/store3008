extends Control
# One choice in the marker picker: a green tile with the marker picture and its name under it.
# Brighter frame when selected. Emits `picked` when tapped.

const MS := preload("res://marker_shapes.gd")
const GREEN := Color(0.2, 1.0, 0.5)

signal picked

var kind = "base"
var selected = false : set = _set_selected

func _set_selected(v: bool) -> void:
    if v != selected:
        selected = v
        queue_redraw()

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_PASS

func _gui_input(e: InputEvent) -> void:
    if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
        picked.emit()

func _draw() -> void:
    var frame = Rect2(Vector2(2, 2), size - Vector2(4, 4))
    draw_rect(frame, Color(0.05, 0.5, 0.2, 0.85) if selected else Color(0.0, 0.15, 0.05, 0.55))
    draw_rect(frame, GREEN if selected else Color(0.2, 1.0, 0.5, 0.4), false, 4.0 if selected else 2.0)
    var u = minf(size.x, size.y) * 0.25
    MS.draw(self, kind, Vector2(size.x * 0.5, size.y * 0.4), u, MS.ORANGE, Color(0.05, 0.5, 0.2) if selected else Color(0.0, 0.15, 0.05))
    var font = ThemeDB.fallback_font
    var t: String = MS.NAMES[kind]
    var w = font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
    draw_string(font, Vector2((size.x - w) * 0.5, size.y - 10.0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, GREEN)
