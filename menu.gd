extends Node
# Main menu, the first thing you see. On the very first launch it asks for your name (saved on the
# device, never asked again), then shows Continue / New Game / Load Save.
# Continue loads the newest save, Load Save lets you pick one (or delete it), New Game starts a fresh
# run. main.gd takes over from there (see save_manager.gd for the hand-over).

const SAVE := preload("res://save_manager.gd")
# Blue background, yellow oval logo: a furniture-store look with our own name and shape of lettering.
const BLUE := Color(0.0, 0.31, 0.64)
const BLUE_DARK := Color(0.0, 0.16, 0.45)
const YELLOW := Color(1.0, 0.86, 0.0)
const MUTED := Color(0.82, 0.9, 1.0)
const WARN := Color(1.0, 0.8, 0.45)

var layer: CanvasLayer
var bg: ColorRect
var content: Control   # whatever screen is showing now

func _ready() -> void:
    get_tree().paused = false
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    layer = CanvasLayer.new()
    add_child(layer)
    bg = ColorRect.new()
    bg.color = BLUE
    layer.add_child(bg)
    _place(bg, 0, 0, 1, 1, 0, 0, 0, 0)
    _show_main()
    _show_intro()   # "created by Verde" on top of the menu for 3 seconds

# The "created by Verde" picture (splash.png) on black for 3 seconds (0.5 fade in, 2 hold, 0.5 fade out) when the game opens,
# before the name screen / main menu. The menu builds itself behind it. Change the times in the three tween lines.
func _show_intro() -> void:
    var tex = load("res://splash.png")
    if tex == null:
        return
    var top = CanvasLayer.new()
    top.layer = 30
    top.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(top)
    var black = ColorRect.new()
    black.color = Color(0, 0, 0)
    top.add_child(black)
    _place(black, 0, 0, 1, 1, 0, 0, 0, 0)
    var pic = TextureRect.new()
    pic.texture = tex
    pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    pic.modulate.a = 0.0
    black.add_child(pic)
    _place(pic, 0, 0, 1, 1, 0, 0, 0, 0)
    var tw = black.create_tween()
    tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
    tw.tween_property(pic, "modulate:a", 1.0, 0.5)
    tw.tween_interval(2.0)
    tw.tween_property(black, "modulate:a", 0.0, 0.5)
    tw.tween_callback(top.queue_free)

func _place(c: Control, al: float, at: float, ar: float, ab: float, ol: float, ot: float, orr: float, ob: float) -> void:
    c.anchor_left = al
    c.anchor_top = at
    c.anchor_right = ar
    c.anchor_bottom = ab
    c.offset_left = ol
    c.offset_top = ot
    c.offset_right = orr
    c.offset_bottom = ob

# Empties the screen and returns a fresh centred area covering the top `height` (0..1) of it.
func _screen(height: float) -> CenterContainer:
    if content != null:
        content.queue_free()
    var cc = CenterContainer.new()
    bg.add_child(cc)
    _place(cc, 0, 0, 1, height, 0, 0, 0, 0)
    content = cc
    return cc

func _label(text: String, size: int, color: Color) -> Label:
    var l = Label.new()
    l.text = text
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.add_theme_font_size_override("font_size", size)
    l.add_theme_color_override("font_color", color)
    return l

func _green_btn(text: String, w: float, h: float) -> Button:
    var b = Button.new()
    b.text = text
    b.custom_minimum_size = Vector2(w, h)
    b.focus_mode = Control.FOCUS_NONE
    b.add_theme_font_size_override("font_size", 26)
    var st = StyleBoxFlat.new()
    st.bg_color = YELLOW
    st.border_color = BLUE_DARK
    st.set_border_width_all(3)
    st.set_corner_radius_all(6)
    var hot = StyleBoxFlat.new()
    hot.bg_color = Color(1.0, 0.93, 0.5)
    hot.border_color = BLUE_DARK
    hot.set_border_width_all(3)
    hot.set_corner_radius_all(6)
    var off = StyleBoxFlat.new()
    off.bg_color = Color(0.2, 0.4, 0.72)
    off.border_color = BLUE_DARK
    off.set_border_width_all(3)
    off.set_corner_radius_all(6)
    b.add_theme_stylebox_override("normal", st)
    b.add_theme_stylebox_override("hover", st)
    b.add_theme_stylebox_override("focus", st)
    b.add_theme_stylebox_override("pressed", hot)
    b.add_theme_stylebox_override("disabled", off)
    for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
        b.add_theme_color_override(n, BLUE_DARK)
    b.add_theme_color_override("font_disabled_color", Color(0.6, 0.72, 0.9))
    return b

# The logo: a yellow oval with "STORE 3008" in heavy blue letters (the font has no bold, so it is drawn a few times, 1 px apart).
func _logo(w: float, h: float) -> Control:
    var c = Control.new()
    c.custom_minimum_size = Vector2(w, h)
    c.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var drawer = func():
        var ctr = c.size * 0.5
        var pts = PackedVector2Array()
        for i in 72:
            var a = TAU * float(i) / 72.0
            pts.append(ctr + Vector2(cos(a) * c.size.x * 0.5, sin(a) * c.size.y * 0.5))
        c.draw_colored_polygon(pts, YELLOW)
        pts.append(pts[0])
        c.draw_polyline(pts, BLUE_DARK, 4.0)
        var font = ThemeDB.fallback_font
        var fs = int(c.size.y * 0.36)
        var txt = "STORE 3008"
        var ts = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
        var base = Vector2(ctr.x - ts.x * 0.5, ctr.y + (font.get_ascent(fs) - font.get_descent(fs)) * 0.5)
        for dx in [-1.0, 0.0, 1.0]:
            for dy in [-1.0, 0.0, 1.0]:
                c.draw_string(font, base + Vector2(dx, dy), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, BLUE_DARK)
    c.draw.connect(drawer)
    return c

# ---------------- New Game: what is your name? ----------------

func _show_name() -> void:
    # The box sits in the top part of the screen so the phone's on-screen keyboard has room underneath.
    var cc = _screen(0.68)
    var box = VBoxContainer.new()
    box.add_theme_constant_override("separation", 14)
    cc.add_child(box)
    box.add_child(_logo(400, 110))
    box.add_child(_label("What is your name?", 32, Color(1, 1, 1)))
    if not SAVE.list_saves().is_empty():
        box.add_child(_label("Your current save will be deleted.", 20, WARN))
    var edit = LineEdit.new()
    edit.max_length = 16
    edit.text = SAVE.load_player_name()
    edit.placeholder_text = "Your name"
    edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
    edit.custom_minimum_size = Vector2(360, 62)
    edit.add_theme_font_size_override("font_size", 28)
    box.add_child(edit)
    var go = _green_btn("Start", 360, 64)
    box.add_child(go)
    var back = _green_btn("Back", 360, 52)
    back.pressed.connect(func(): _show_main())
    box.add_child(back)
    var done = func():
        var n = edit.text.strip_edges()
        SAVE.save_player_name(n if n != "" else "Survivor")
        SAVE.delete_all()   # one save only: a new game replaces it
        _start_new()
    go.pressed.connect(done)
    edit.text_submitted.connect(func(_t): done.call())
    edit.grab_focus.call_deferred()

# ---------------- the main menu ----------------

func _show_main(message: String = "") -> void:
    var cc = _screen(1.0)
    var box = VBoxContainer.new()
    box.add_theme_constant_override("separation", 16)
    cc.add_child(box)
    box.add_child(_logo(480, 170))
    var saves: Array = SAVE.list_saves()
    if not saves.is_empty():
        box.add_child(_label("Welcome back, %s" % str(saves[0].get("name", "Survivor")), 26, MUTED))
    var gap = Control.new()
    gap.custom_minimum_size = Vector2(0, 18)
    box.add_child(gap)
    var cont = _green_btn("Continue", 440, 76)
    cont.disabled = saves.is_empty()
    cont.pressed.connect(_continue)
    box.add_child(cont)
    if not saves.is_empty():
        box.add_child(_label(SAVE.describe(saves[0]), 18, MUTED))
    var nb = _green_btn("New Game", 440, 76)
    nb.pressed.connect(_show_name)
    box.add_child(nb)
    var lb = _green_btn("Load Save", 440, 76)
    lb.disabled = saves.is_empty()
    lb.pressed.connect(_show_saves)
    box.add_child(lb)
    var gb = _green_btn("", 440, 56)
    gb.text = _gfx_text()
    gb.pressed.connect(_toggle_gfx.bind(gb))
    box.add_child(gb)
    if message != "":
        box.add_child(_label(message, 22, WARN))

func _toggle_gfx(b: Button) -> void:
    SAVE.set_low_graphics(not SAVE.load_low_graphics())
    b.text = _gfx_text()

func _gfx_text() -> String:
    return "Graphics: LOW (smoother)" if SAVE.load_low_graphics() else "Graphics: NORMAL"

func _continue() -> void:
    var saves: Array = SAVE.list_saves()
    if saves.is_empty():
        return
    _start_load(str(saves[0]["id"]))

func _start_new() -> void:
    SAVE.pending_mode = "new"
    SAVE.pending_data = {}
    SAVE.current_id = ""
    get_tree().change_scene_to_file("res://main.tscn")

func _start_load(id: String) -> void:
    var body: Dictionary = SAVE.read_body(id)
    if body.is_empty():
        _show_main("That save could not be read.")
        return
    SAVE.pending_mode = "load"
    SAVE.pending_data = body
    SAVE.current_id = id
    get_tree().change_scene_to_file("res://main.tscn")

# ---------------- load save: pick one, or delete it ----------------

func _show_saves() -> void:
    var cc = _screen(1.0)
    var box = VBoxContainer.new()
    box.add_theme_constant_override("separation", 14)
    cc.add_child(box)
    box.add_child(_label("LOAD SAVE", 48, YELLOW))
    var scroll = ScrollContainer.new()
    scroll.custom_minimum_size = Vector2(940, 360)
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    box.add_child(scroll)
    var list = VBoxContainer.new()
    list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    list.add_theme_constant_override("separation", 10)
    scroll.add_child(list)
    var saves: Array = SAVE.list_saves()
    if saves.is_empty():
        list.add_child(_label("No saves yet.", 26, MUTED))
    for h in saves:
        var id = str(h["id"])
        var row = HBoxContainer.new()
        row.add_theme_constant_override("separation", 10)
        list.add_child(row)
        var text = _label(SAVE.describe(h), 22, YELLOW)
        text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
        text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        row.add_child(text)
        var load_b = _green_btn("Load", 140, 64)
        load_b.pressed.connect(func(): _start_load(id))
        row.add_child(load_b)
        # Delete asks twice: the first tap turns the button into "Sure?".
        var del = _green_btn("Delete", 140, 64)
        var armed = [false]
        var on_del = func():
            if not armed[0]:
                armed[0] = true
                del.text = "Sure?"
            else:
                SAVE.delete(id)
                _show_saves()
        del.pressed.connect(on_del)
        row.add_child(del)
    var back = _green_btn("Back", 260, 70)
    back.pressed.connect(func(): _show_main())
    box.add_child(back)
