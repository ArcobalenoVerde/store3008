extends Node3D
# Attach to the root Node3D of main.tscn. Builds the whole prototype in code.

const GD := preload("res://gamedata.gd")
const FARM := preload("res://farming.gd")
const ICON := preload("res://ui_icons.gd")
const BICON := preload("res://build_icon.gd")
const SLOT := preload("res://bag_slot.gd")
const STATS := preload("res://stats.gd")
const MS := preload("res://marker_shapes.gd")
const MTILE := preload("res://marker_tile.gd")
const SAVE := preload("res://save_manager.gd")
const BAG_SLOT := 60.0   # size of one square in the bag grid
const GREEN := Color(0.2, 1.0, 0.5)   # build bar colour (Fallout 4 style)

var player
var builder
var clock
var stats
var store
var env: Environment
var hud: Label
var hunt            # hunt.gd: spawns the employees on hunt days
var day_label: Label
var day_note: Label
var day_pips: Array = []
var prompt: Label
var toast_label: Label
var toast_t = 0.0
var gain_box: VBoxContainer   # popup cards for materials gained by dismantling
var bag_panel: PanelContainer
var bag_scroll: ScrollContainer
var bag_grid: GridContainer
var bag_info: Label
var bag_actions: HBoxContainer
var bag_mats: Label
var compass                  # compass.gd: N/E/S/W bar under the day counter, shows the markers
var mark_panel: PanelContainer   # pick an icon, place a marker, list / remove markers
var mark_kind = "base"       # icon the next marker will use
var mark_tiles = {}
var mark_list: VBoxContainer
var mark_rows: Array = []    # [marker, distance label], same order as compass.markers
var mark_count = {}          # how many of each kind were placed (for the names Base 1, Food 2 ...)
var bag_sel = ""             # "kind|name" of the selected bag square
var decor                    # decor.gd: put food from the bag down on tables, shelves, fridges
var decor_row: HBoxContainer # Put here / Rotate / Done, only while putting something down
var bars = {}
var icons = {}               # meter icons (ui_icons.gd), keyed like bars
var act = {}                 # buttons that only show when they apply: Use, Grab, Dismantle, Sleep, Remove
var ctx_row: HBoxContainer    # Use / Grab / Dismantle / Sleep
var touch_btns: Array = []     # [button, callable]: Jump and Run react to a finger even while another finger holds the move stick
var main_btns = {}           # Build, Bag, Jump (always there) - Build and Bag hide while building
var build_root: VBoxContainer # the build bar: pieces in a row, selected one framed, EXIT under it
var build_scroll: ScrollContainer
var build_box: HBoxContainer
var build_note: Label
var build_row: HBoxContainer  # Prev / Place / Rotate / Next / Remove, only while building
var build_sig = ""
var spin_panel: PanelContainer   # rotation panel: arrow / X Y Z / Reset, only while placing furniture or putting an item down
var spin_label: Label
var spin_btns: Array = []        # the X, Y and Z buttons (the selected axis is lit)
var spin_sig = ""
var cur_hint = ""
var looked = null
var sleep_origin = Vector3.ZERO
var plant_t = 0.0
var save_btn: Button          # top right: save the game and go back to the main menu
var save_dialog: Control      # "Save and go back to the main menu?" (pauses the game while it is open)

func _ready() -> void:
    _make_world()
    _make_player()
    _make_builder()
    _make_clock()
    _make_stats()
    _make_hunt()
    _make_sfx()
    _make_store()
    _make_decor()
    _make_ui()
    _refresh_bag()
    # The name is asked once, on the menu screen (menu.gd); a loaded save brings its own name along.
    stats.player_name = SAVE.load_player_name()
    if stats.player_name == "":
        stats.player_name = "Survivor"
    var data: Dictionary = SAVE.pending_data
    var loading = SAVE.pending_mode == "load" and not data.is_empty()
    SAVE.pending_mode = ""
    SAVE.pending_data = {}
    if not loading:
        SAVE.current_id = ""   # a new game has no save file until you save it
    FARM.world_time = 0.0
    if loading:
        await _apply_save(data)
    else:
        await _respawn_random()   # no spawn point: you start somewhere random too
    hunt.scatter()            # the employees are placed around the whole map, away from you

func _make_world() -> void:
    var we = WorldEnvironment.new()
    env = Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.1, 0.12, 0.1)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.8, 0.85, 0.8)
    env.ambient_light_energy = 0.5
    env.fog_enabled = true
    env.fog_density = 0.04
    env.fog_light_color = Color(0.1, 0.12, 0.1)
    we.environment = env
    add_child(we)

    # Floors come from the endless chunk generator (world_gen.gd). One global light
    # stands in for the ceiling lights: it goes out at night with the rest.
    var sun = DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-55, 30, 0)
    sun.light_energy = 0.7
    sun.light_color = Color(1.0, 0.97, 0.9)
    sun.add_to_group("store_lights")
    add_child(sun)

func _make_player() -> void:
    player = CharacterBody3D.new()
    player.set_script(load("res://player.gd"))
    player.position = Vector3(0, 0.2, 0)   # only until _ready finishes: _start_random() moves you
    add_child(player)

func _make_builder() -> void:
    builder = Node3D.new()
    builder.set_script(load("res://build_system.gd"))
    add_child(builder)
    builder.cam = player.cam
    builder.message.connect(_toast)

func _make_decor() -> void:
    decor = Node3D.new()
    decor.set_script(load("res://decor.gd"))
    add_child(decor)
    decor.cam = player.cam
    decor.player = player
    decor.stats = stats
    decor.store = store
    decor.message.connect(_toast)

func _make_sfx() -> void:
    var sfx = Node.new()
    sfx.set_script(load("res://sfx.gd"))
    sfx.clock = clock
    sfx.hunt = hunt
    sfx.player = player
    add_child(sfx)

func _make_clock() -> void:
    clock = Node.new()
    clock.set_script(load("res://day_night.gd"))
    clock.env = env
    add_child(clock)

func _make_stats() -> void:
    stats = Node.new()
    stats.set_script(load("res://stats.gd"))
    add_child(stats)
    stats.died.connect(_on_died)
    stats.bag_changed.connect(_refresh_bag)
    stats.notice.connect(_toast)
    stats.gained.connect(_on_gained)
    builder.stats = stats
    stats.bag_changed.connect(builder.refresh)

# ---------------- saving and loading (save_manager.gd, menu.gd) ----------------

# Everything that makes up the running game. The mall is rebuilt from its seed (store.to_save).
func _make_save() -> Dictionary:
    var pos: Vector3 = player.global_position
    var pitch = 0.0
    if player.pose != "" or player.busy:
        pos = player.pose_return   # sitting or lying: you get up again where you were standing
    else:
        pitch = player.cam.rotation.x
    return {
        "version": SAVE.VERSION,
        "player": {"pos": pos, "yaw": player.rotation.y, "pitch": pitch},
        "stats": stats.to_save(),
        "clock": {"day": clock.day, "t": clock.t, "night": clock.is_night},
        "world_time": FARM.world_time,
        "world": store.to_save(),
        "built": builder.to_save(),
        "markers": compass.markers.duplicate(true),
        "mark_count": mark_count.duplicate(),
    }

# Puts a loaded save into the freshly built game.
func _apply_save(d: Dictionary) -> void:
    var pl: Dictionary = d.get("player", {})
    var pos: Vector3 = pl.get("pos", Vector3(0, 0.2, 0))
    player.set_physics_process(false)
    player.velocity = Vector3.ZERO
    stats.from_save(d.get("stats", {}))
    FARM.world_time = float(d.get("world_time", 0.0))
    store.from_save(d.get("world", {}))   # first, so store.day matches the clock when the morning signal fires
    var ck: Dictionary = d.get("clock", {})
    clock.day = int(ck.get("day", 1))
    clock.t = float(ck.get("t", 0.05))
    clock.is_night = false
    clock._set_night(bool(ck.get("night", false)))   # lights, fog and the day / night signals
    builder.from_save(d.get("built", []))
    compass.markers = d.get("markers", []).duplicate(true)
    mark_count = d.get("mark_count", {}).duplicate()
    _rebuild_mark_list()
    store.load_around(pos)
    player.global_position = pos
    player.rotation.y = float(pl.get("yaw", 0.0))
    player.cam.rotation.x = clampf(float(pl.get("pitch", 0.0)), -1.4, 1.4)
    await get_tree().physics_frame
    await get_tree().physics_frame
    player.velocity = Vector3.ZERO
    player.set_physics_process(true)
    get_tree().call_group("sfx", "reset_audio")   # the right day / night music
    _toast("Welcome back, %s" % stats.player_name)

func _open_save_dialog() -> void:
    if save_dialog.visible:
        return
    if builder.active:
        builder.toggle_build()
    decor.stop()
    bag_panel.visible = false
    mark_panel.visible = false
    player.move_touch = -1   # a finger that was on the stick can't release it while the game is paused
    player.look_touch = -1
    player.move_vec = Vector2.ZERO
    save_dialog.visible = true
    get_tree().paused = true
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _close_save_dialog() -> void:
    save_dialog.visible = false
    get_tree().paused = false
    if _on_pc():
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# Save, then back to the main menu. A new game gets its file now; a loaded one is overwritten.
func _save_and_exit() -> void:
    var id: String = SAVE.current_id
    if id == "":
        id = SAVE.new_id()
    var header = SAVE.make_header(stats.player_name, clock.week(), clock.week_day())
    if SAVE.write(id, header, _make_save()):
        SAVE.current_id = id
        get_tree().paused = false
        get_tree().change_scene_to_file("res://menu.tscn")
    else:
        _close_save_dialog()
        _toast("Could not save the game")

func _make_save_ui(layer: CanvasLayer) -> void:
    save_btn = _green_btn("F5) SAVE" if _on_pc() else "SAVE", 130, 56, _open_save_dialog)
    save_btn.add_theme_font_size_override("font_size", 22)
    layer.add_child(save_btn)
    _place(save_btn, 1, 0, 1, 0, -150 - sm_r, 20 + sm_t, -20 - sm_r, 76 + sm_t)
    # The question: its own layer on top, and it keeps working while the game is paused.
    var dl = CanvasLayer.new()
    dl.layer = 20
    dl.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(dl)
    var dim = ColorRect.new()
    dim.color = Color(0.0, 0.0, 0.0, 0.7)
    dim.visible = false
    dl.add_child(dim)
    _place(dim, 0, 0, 1, 1, 0, 0, 0, 0)
    save_dialog = dim
    var cc = CenterContainer.new()
    dim.add_child(cc)
    _place(cc, 0, 0, 1, 1, 0, 0, 0, 0)
    var box = VBoxContainer.new()
    box.add_theme_constant_override("separation", 22)
    cc.add_child(box)
    var t = Label.new()
    t.text = "Save the game and go back\nto the main menu?"
    t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    t.add_theme_font_size_override("font_size", 32)
    box.add_child(t)
    var row = HBoxContainer.new()
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 20)
    box.add_child(row)
    row.add_child(_green_btn("Cancel", 200, 76, _close_save_dialog))
    row.add_child(_green_btn("Save & Exit", 260, 76, _save_and_exit))

func _make_hunt() -> void:
    hunt = Node3D.new()
    hunt.set_script(load("res://hunt.gd"))
    hunt.clock = clock
    hunt.player = player
    hunt.stats = stats
    add_child(hunt)
    hunt.hunt_started.connect(func():
        if hunt.swarm:
            _toast("BLOOD NIGHT! Week %d: %d employees are hunting you!" % [clock.week(), hunt.count_now()])
        else:
            _toast("Night falls: employees chase you if they see you."))
    hunt.hunt_ended.connect(func(): _toast("The employees went back to work."))

func _make_store() -> void:
    store = Node3D.new()
    store.set_script(load("res://world_gen.gd"))
    store.player = player
    hunt.store = store
    store.day = clock.week()   # cafeteria food is keyed by week: it only comes back once a week
    add_child(store)
    clock.day_started.connect(_on_day_started)

# Every morning the cafeterias put out fresh food.
func _on_day_started() -> void:
    # Food only restocks when a new week starts (store.day holds the week number).
    if clock.week() != store.day:
        store.day = clock.week()
        store.restock_food()   # mall food grows back too (the cafeterias refill themselves)
        get_tree().call_group("cafeteria", "restock")

# Places a control with explicit anchors and offsets (set_anchors_preset alone left several
# pieces of the UI stuck in the top-left corner on Android).
func _place(c: Control, al: float, at: float, ar: float, ab: float, ol: float, ot: float, orr: float, ob: float) -> void:
    c.anchor_left = al
    c.anchor_top = at
    c.anchor_right = ar
    c.anchor_bottom = ab
    c.offset_left = ol
    c.offset_top = ot
    c.offset_right = orr
    c.offset_bottom = ob

# How far the phone's screen cut-outs / system bars eat into each edge, in UI units.
func _calc_safe() -> void:
    var win = DisplayServer.window_get_size()
    var sa = DisplayServer.get_display_safe_area()
    var vp = get_viewport().get_visible_rect().size
    if win.x <= 0 or win.y <= 0:
        return
    var k: float = vp.x / float(win.x)
    sm_l = maxf(0.0, float(sa.position.x) * k)
    sm_t = maxf(0.0, float(sa.position.y) * k)
    sm_r = maxf(0.0, float(win.x - sa.end.x) * k)
    sm_b = maxf(0.0, float(win.y - sa.end.y) * k)

var meters_box: VBoxContainer   # health / hunger / thirst / sleep bars: sits right under the HUD text
var sm_l: float = 0.0
var sm_t: float = 0.0
var sm_r: float = 0.0
var sm_b: float = 0.0

func _make_ui() -> void:
    _calc_safe()
    var layer = CanvasLayer.new()
    add_child(layer)
    hud = Label.new()
    hud.position = Vector2(24 + sm_l, 20 + sm_t)
    hud.add_theme_font_size_override("font_size", 22)
    # Stay in the free left column (the day / compass block starts further right) and wrap instead of running under it.
    hud.custom_minimum_size = Vector2(350, 0)
    hud.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    layer.add_child(hud)

    _make_day_ui(layer)

    var meters = VBoxContainer.new()
    meters_box = meters
    meters.position = Vector2(24 + sm_l, 165 + sm_t)
    meters.add_theme_constant_override("separation", 6)
    layer.add_child(meters)
    var tints = {"health": Color(1, 0.35, 0.35), "hunger": Color(1, 0.7, 0.25), "thirst": Color(0.4, 0.8, 1), "sleep": Color(0.7, 0.6, 1)}
    for k in tints:
        var row = HBoxContainer.new()
        row.add_theme_constant_override("separation", 10)
        var ic = Control.new()
        ic.set_script(ICON)
        ic.kind = k
        ic.tint = tints[k]
        ic.custom_minimum_size = Vector2(30, 30)
        var pb = ProgressBar.new()
        pb.custom_minimum_size = Vector2(230, 16)
        pb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        pb.max_value = 100.0
        pb.show_percentage = false
        pb.modulate = tints[k]
        row.add_child(ic)
        row.add_child(pb)
        meters.add_child(row)
        bars[k] = pb
        icons[k] = ic

    var ch = Label.new()
    ch.text = "+"
    ch.add_theme_font_size_override("font_size", 32)
    layer.add_child(ch)
    ch.set_anchors_and_offsets_preset(Control.PRESET_CENTER)

    prompt = Label.new()
    prompt.custom_minimum_size = Vector2(560, 40)
    prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    prompt.add_theme_font_size_override("font_size", 26)
    layer.add_child(prompt)
    prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    prompt.position.y += 50

    toast_label = Label.new()
    toast_label.custom_minimum_size = Vector2(520, 40)
    toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    toast_label.add_theme_font_size_override("font_size", 26)
    toast_label.modulate = Color(1, 0.45, 0.4)
    toast_label.visible = false   # messages are green cards now (see _show_card)
    layer.add_child(toast_label)
    toast_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
    toast_label.position.y += 190 + sm_t   # right under the day / compass block, not on top of it

    gain_box = VBoxContainer.new()
    gain_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(gain_box)
    _place(gain_box, 1, 0, 1, 0, -20 - sm_r, 90 + sm_t, -20 - sm_r, 90 + sm_t)
    gain_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN

    _make_bag_ui(layer)
    _make_mark_ui(layer)

    _make_build_ui(layer)
    _make_buttons(layer)
    _make_save_ui(layer)

# Build / Bag / Run / Jump: a picture button in the same green look as the build bar and the bag.
func _icon_btn(kind: String, s: float, cb: Callable) -> Control:
    var b = Control.new()
    b.set_script(load("res://action_icon.gd"))
    b.kind = kind
    b.custom_minimum_size = Vector2(s, s)
    b.pressed.connect(cb)
    return b

# PC-only hints (ESC, key letters) are only shown when not playing on a phone.
func _on_pc() -> bool:
    return not OS.has_feature("mobile")

func _btn(text: String, w: float, h: float, cb: Callable) -> Button:
    var b = Button.new()
    b.text = text
    b.custom_minimum_size = Vector2(w, h)
    b.focus_mode = Control.FOCUS_NONE
    b.pressed.connect(cb)
    return b

# A button in the build-menu look: dark green glass with a green frame and green text.
func _green_btn(text: String, w: float, h: float, cb: Callable) -> Button:
    var b = _btn(text, w, h, cb)
    _style_green(b)
    return b

func _style_green(b: Button, lit: bool = false) -> void:
    var st = StyleBoxFlat.new()
    st.bg_color = Color(0.02, 0.28, 0.1, 0.7)
    st.border_color = GREEN
    st.set_border_width_all(3)
    if lit:   # a selected toggle (the axis the rotate arrow spins around)
        st.bg_color = Color(0.08, 0.6, 0.28, 0.95)
        st.set_border_width_all(4)
    var hot = StyleBoxFlat.new()
    hot.bg_color = Color(0.05, 0.5, 0.2, 0.85)
    hot.border_color = GREEN
    hot.set_border_width_all(3)
    b.add_theme_stylebox_override("normal", st)
    b.add_theme_stylebox_override("hover", st)
    b.add_theme_stylebox_override("focus", st)
    b.add_theme_stylebox_override("pressed", hot)
    for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
        b.add_theme_color_override(n, GREEN)

# Bottom right: Use / Grab / Dismantle / Sleep only appear when they apply to what you aim at
# (or to where you stand); Build, Bag and Jump are always there. While building, the build bar
# (see _make_build_ui) and a row of Prev / Place / Rotate / Next / Remove take over.
func _make_buttons(layer: CanvasLayer) -> void:
    var col = VBoxContainer.new()
    col.add_theme_constant_override("separation", 10)
    layer.add_child(col)
    _place(col, 1, 1, 1, 1, -20 - sm_r, -20 - sm_b, -20 - sm_r, -20 - sm_b)
    col.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    col.grow_vertical = Control.GROW_DIRECTION_BEGIN

    ctx_row = HBoxContainer.new()
    ctx_row.size_flags_horizontal = Control.SIZE_SHRINK_END
    ctx_row.add_theme_constant_override("separation", 10)
    col.add_child(ctx_row)
    var handlers = {"Use": Callable(self, "_use"), "Grab": Callable(self, "_grab"), "Dismantle": Callable(self, "_dismantle"), "Lock": Callable(self, "_lock"), "Sleep": Callable(self, "_sleep"), "Stand up": Callable(player, "stand_up")}
    for label in handlers:
        var b = _green_btn(label, 150, 80, handlers[label])
        b.visible = false
        ctx_row.add_child(b)
        act[label] = b

    var main_row = HBoxContainer.new()
    main_row.size_flags_horizontal = Control.SIZE_SHRINK_END
    main_row.add_theme_constant_override("separation", 10)
    col.add_child(main_row)
    var bb = _icon_btn("build", 100, func(): builder.toggle_build())
    var bg = _icon_btn("bag", 100, _toggle_bag)
    var bm = _icon_btn("mark", 100, _toggle_mark)
    var br = _icon_btn("run", 120, func(): player.toggle_run())
    br.size_flags_vertical = Control.SIZE_SHRINK_END
    var bj = _icon_btn("jump", 120, func(): player.jump())
    bj.size_flags_vertical = Control.SIZE_SHRINK_END
    for b in [bb, bg, bm, br, bj]:
        main_row.add_child(b)
    main_btns["Build"] = bb
    main_btns["Bag"] = bg
    main_btns["Mark"] = bm
    main_btns["Run"] = br
    main_btns["Jump"] = bj
    # With the move stick held by one finger, a normal Button won't see a second finger (touch is emulated
    # as ONE mouse). So Run and Jump are triggered from the raw touch event in _input instead.
    for tb in [[br, func(): player.toggle_run()], [bj, func(): player.jump()]]:
        tb[0].mouse_filter = Control.MOUSE_FILTER_IGNORE
        touch_btns.append(tb)

    build_row = HBoxContainer.new()
    build_row.visible = false
    build_row.add_theme_constant_override("separation", 10)
    layer.add_child(build_row)
    _place(build_row, 0.5, 1, 0.5, 1, 0, -14 - sm_b, 0, -14 - sm_b)
    build_row.grow_horizontal = Control.GROW_DIRECTION_BOTH
    build_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
    build_row.add_child(_green_btn("ESC) EXIT" if _on_pc() else "EXIT", 150, 64, func(): builder.toggle_build()))
    build_row.add_child(_green_btn("<", 70, 64, func(): builder.prev_piece()))
    build_row.add_child(_green_btn("Place", 120, 64, func(): builder.place()))
    build_row.add_child(_green_btn("Rotate", 120, 64, func(): builder.rotate_piece()))
    build_row.add_child(_green_btn(">", 70, 64, func(): builder.next_piece()))
    var rm = _green_btn("Remove", 120, 64, func(): builder.remove())
    rm.visible = false
    build_row.add_child(rm)
    act["Remove"] = rm

    # Putting food down from the bag: Put here / Rotate / Done.
    decor_row = HBoxContainer.new()
    decor_row.visible = false
    decor_row.add_theme_constant_override("separation", 10)
    layer.add_child(decor_row)
    _place(decor_row, 0.5, 1, 0.5, 1, 0, -14 - sm_b, 0, -14 - sm_b)
    decor_row.grow_horizontal = Control.GROW_DIRECTION_BOTH
    decor_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
    decor_row.add_child(_green_btn("Done", 130, 64, func(): decor.stop()))
    decor_row.add_child(_green_btn("Put here", 170, 64, func(): decor.place()))
    decor_row.add_child(_green_btn("Rotate", 120, 64, func(): decor.rotate_item()))

    # Rotation panel, right side above Run / Jump, only while placing furniture (build bar or bag): the arrow spins it (hold to keep spinning), X / Y / Z pick the axis (tap the lit one again to
    # reverse the direction), Reset goes back to the starting angle.
    spin_panel = PanelContainer.new()
    spin_panel.visible = false
    var spb = StyleBoxFlat.new()
    spb.bg_color = Color(0.02, 0.2, 0.08, 0.8)
    spb.border_color = GREEN
    spb.set_border_width_all(3)
    spb.set_content_margin_all(10)
    spin_panel.add_theme_stylebox_override("panel", spb)
    layer.add_child(spin_panel)
    _place(spin_panel, 1, 1, 1, 1, -20 - sm_r, -150 - sm_b, -20 - sm_r, -150 - sm_b)
    spin_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    spin_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
    var sbox = VBoxContainer.new()
    sbox.add_theme_constant_override("separation", 6)
    spin_panel.add_child(sbox)
    spin_label = Label.new()
    spin_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    spin_label.add_theme_font_size_override("font_size", 18)
    spin_label.add_theme_color_override("font_color", GREEN)
    sbox.add_child(spin_label)
    var srow = HBoxContainer.new()
    srow.add_theme_constant_override("separation", 10)
    sbox.add_child(srow)
    var arrow = _icon_btn("rotate", 96, _spin_arrow)
    arrow.repeat = true
    srow.add_child(arrow)
    var scol = VBoxContainer.new()
    scol.add_theme_constant_override("separation", 8)
    srow.add_child(scol)
    var arow = HBoxContainer.new()
    arow.add_theme_constant_override("separation", 6)
    scol.add_child(arow)
    for i in 3:
        var ax = i
        var ab = _green_btn("XYZ"[i], 62, 44, func(): _spin_axis(ax))
        arow.add_child(ab)
        spin_btns.append(ab)
    scol.add_child(_green_btn("Reset", 198, 44, _spin_reset))

# The build bar, in the style of the Fallout 4 workshop menu: a translucent green strip with a
# tile for every piece you can build or place, the selected one framed with its name above it,
# a line with what it costs, and ESC) EXIT underneath.
func _make_build_ui(layer: CanvasLayer) -> void:
    build_root = VBoxContainer.new()
    build_root.visible = false
    build_root.add_theme_constant_override("separation", 4)
    layer.add_child(build_root)
    # Low on the screen, just above the button row, so the view of where you place stays clear.
    _place(build_root, 0.27, 1, 0.73, 1, 0, -86 - sm_b, 0, -86 - sm_b)
    build_root.grow_vertical = Control.GROW_DIRECTION_BEGIN
    var strip = PanelContainer.new()
    var sb = StyleBoxFlat.new()
    sb.bg_color = Color(0.02, 0.28, 0.1, 0.62)
    sb.border_color = GREEN
    sb.border_width_left = 3
    sb.border_width_right = 3
    sb.content_margin_left = 10
    sb.content_margin_right = 10
    sb.content_margin_top = 2
    sb.content_margin_bottom = 2
    strip.add_theme_stylebox_override("panel", sb)
    build_root.add_child(strip)
    build_scroll = ScrollContainer.new()
    build_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    build_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    build_scroll.custom_minimum_size = Vector2(0, 116)
    strip.add_child(build_scroll)
    build_box = HBoxContainer.new()
    build_box.add_theme_constant_override("separation", 6)
    build_scroll.add_child(build_box)
    build_note = Label.new()
    build_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    build_note.add_theme_font_size_override("font_size", 20)
    build_note.add_theme_color_override("font_color", GREEN)
    build_root.add_child(build_note)
    builder.list_changed.connect(func(): build_sig = "")

func _rebuild_build_bar() -> void:
    for c in build_box.get_children():
        build_box.remove_child(c)
        c.queue_free()
    var sel = null
    for i in builder.names.size():
        var t = str(builder.names[i])
        var have = int(stats.furn.get(t, 0))
        var ic = Control.new()
        ic.set_script(BICON)
        ic.piece = t
        ic.selected = (i == builder.idx)
        ic.affordable = have > 0 or stats.can_afford(GD.COST[t])
        ic.tag = ("x%d" % have) if have > 0 else ""
        var n = i
        ic.picked.connect(func(): builder.select_index(n))
        build_box.add_child(ic)
        if i == builder.idx:
            sel = ic
    var pname = ""
    if not builder.names.is_empty():
        pname = str(builder.current()).replace("_", " ").to_upper() + "  -  "
    if builder.names.is_empty():
        build_note.text = "Nothing to build yet. Dismantle furniture to learn how."
        build_note.add_theme_color_override("font_color", Color(1, 0.5, 0.4))
    else:
        var p = str(builder.current())
        var have2 = int(stats.furn.get(p, 0))
        if have2 > 0:
            build_note.text = pname + "In your bag: %d  (free to place)" % have2
            build_note.add_theme_color_override("font_color", GREEN)
        else:
            build_note.text = pname + "Needs %s" % GD.text_of(GD.COST[p])
            build_note.add_theme_color_override("font_color", GREEN if stats.can_afford(GD.COST[p]) else Color(1, 0.5, 0.4))
    if sel != null:
        _scroll_to(sel)

func _scroll_to(ctrl: Control) -> void:
    await get_tree().process_frame
    if is_instance_valid(ctrl) and build_scroll != null:
        build_scroll.ensure_control_visible(ctrl)

# Show / hide the build bar and the buttons that go with it, and keep the bar in step with the builder.
func _sync_build_ui() -> void:
    if (builder.active or decor.active) and player.pose != "":
        player.stand_up()
    if builder.active and decor.active:
        decor.stop()
    var on: bool = builder.active
    var dec: bool = decor.active
    if build_root.visible != on:
        build_root.visible = on
        build_row.visible = on
        build_sig = ""
        if on:
            bag_panel.visible = false
            mark_panel.visible = false
    decor_row.visible = dec
    _sync_spin_ui()
    var busy: bool = on or dec
    ctx_row.visible = not busy and not bag_panel.visible and not mark_panel.visible   # they would sit on top of the panel's own buttons
    main_btns["Build"].visible = not busy
    main_btns["Bag"].visible = not busy
    main_btns["Mark"].visible = not busy
    if busy:
        mark_panel.visible = false
    if not on:
        return
    var sig = "%d|%d|%s|%s" % [builder.idx, builder.names.size(), str(stats.mats), str(stats.furn)]
    if sig != build_sig:
        build_sig = sig
        _rebuild_build_bar()
    act["Remove"].visible = builder.can_remove()

# What the rotation panel turns: only the furniture you are placing (build bar or Bag > Place), so the panel
# takes no screen space otherwise. Not floors / walls / stairs (they snap to the grid), not doors / glass panes,
# and not food you put down (that keeps the plain Rotate button).
func _spin_target():
    if builder.active and builder.spin_ok():
        return builder
    return null

func _spin_arrow() -> void:
    var t = _spin_target()
    if t != null:
        t.spin.spin()

func _spin_axis(a: int) -> void:
    var t = _spin_target()
    if t != null:
        t.spin.set_axis(a)

func _spin_reset() -> void:
    var t = _spin_target()
    if t != null:
        t.reset_spin()

# Show / hide the rotation panel and keep its angle text and the lit axis in step.
func _sync_spin_ui() -> void:
    var t = _spin_target()
    spin_panel.visible = t != null
    if t == null:
        spin_sig = ""
        return
    var s = t.spin
    var sig = "%d|%d|%s" % [s.axis, int(s.dir), str(s.angles)]
    if sig == spin_sig:
        return
    spin_sig = sig
    spin_label.text = s.text()
    for i in 3:
        var b: Button = spin_btns[i]
        b.text = ("XYZ"[i] + (" +" if s.dir > 0.0 else " -")) if i == s.axis else "XYZ"[i]
        _style_green(b, i == s.axis)

func _use_label() -> String:
    if not cur_hint.begins_with("Use ("):
        return ""
    var inner = cur_hint.substr(5)
    var e = inner.find(")")
    if e < 0:
        return "Use"
    return inner.substr(0, e).capitalize()

func _near_bed() -> bool:
    for b in get_tree().get_nodes_in_group("bed"):
        if b.global_position.distance_to(player.global_position) <= 3.5:
            return true
    return false

# Only show the buttons that do something right now.
func _update_actions() -> void:
    var building: bool = builder.active or decor.active
    var posed: bool = player.pose != ""
    var ok: bool = (not building) and (not posed) and looked != null and is_instance_valid(looked)
    var use_t = ""
    var grab_ok = false
    var dis_ok = false
    if ok:
        if looked.has_meta("item"):
            grab_ok = true
            var food = str(looked.get_meta("item"))
            if STATS.ITEMS.has(food):
                use_t = STATS.verb_of(food)
        else:
            if looked.has_meta("interact"):
                use_t = _use_label()
            if looked.has_meta("furn"):
                grab_ok = true
                dis_ok = true
    act["Use"].visible = use_t != ""
    if use_t != "":
        act["Use"].text = use_t
    act["Grab"].visible = grab_ok
    act["Dismantle"].visible = dis_ok
    var lock_ok: bool = ok and looked.has_meta("lockable")
    act["Lock"].visible = lock_ok
    if lock_ok:
        act["Lock"].text = "Unlock" if bool(looked.get_meta("locked", false)) else "Lock"
    act["Sleep"].visible = stats.sleeping or ((not building) and _near_bed())
    act["Sleep"].text = "Wake up" if stats.sleeping else "Sleep"
    act["Stand up"].visible = posed and not building

# Top centre: "WEEK 2 · DAY 3 / 7", seven pips (today lit, hunt day red) and a line about the next hunt.
func _make_day_ui(layer: CanvasLayer) -> void:
    var panel = PanelContainer.new()
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(panel)
    _place(panel, 0.5, 0, 0.5, 0, 0, 10 + sm_t, 0, 10 + sm_t)
    panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
    var box = VBoxContainer.new()
    box.mouse_filter = Control.MOUSE_FILTER_IGNORE
    panel.add_child(box)

    day_label = Label.new()
    day_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    day_label.add_theme_font_size_override("font_size", 30)
    box.add_child(day_label)

    var row = HBoxContainer.new()
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_theme_constant_override("separation", 6)
    box.add_child(row)
    for i in clock.days_per_week:
        var pip = ColorRect.new()
        pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
        pip.custom_minimum_size = Vector2(34, 10)
        row.add_child(pip)
        day_pips.append(pip)

    day_note = Label.new()
    day_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    day_note.add_theme_font_size_override("font_size", 20)
    box.add_child(day_note)

    # Compass right under the day / week block.
    compass = Control.new()
    compass.set_script(load("res://compass.gd"))
    compass.mouse_filter = Control.MOUSE_FILTER_IGNORE
    compass.custom_minimum_size = Vector2(480, 78)
    compass.player = player
    box.add_child(compass)

func _update_day_ui() -> void:
    var wd: int = clock.week_day()
    day_label.text = "WEEK %d  ·  DAY %d / %d" % [clock.week(), wd, clock.days_per_week]
    for i in day_pips.size():
        var n = i + 1
        var c = Color(0.35, 0.35, 0.35)          # a normal day
        if n == clock.hunt_day:
            c = Color(0.55, 0.15, 0.15)           # hunt day
        if n == wd:
            c = Color(1.0, 0.2, 0.2) if n == clock.hunt_day else Color(1.0, 0.85, 0.3)   # today
        day_pips[i].color = c
    if clock.is_hunt_day() and clock.is_night:
        day_note.text = "BLOOD NIGHT: %d EMPLOYEES ARE HUNTING YOU" % hunt.count_now()
        day_note.add_theme_color_override("font_color", Color(1, 0.3, 0.3))
    elif clock.is_hunt_day():
        day_note.text = "BLOOD NIGHT TONIGHT: %d employees" % hunt.count_now()
        day_note.add_theme_color_override("font_color", Color(1, 0.6, 0.3))
    elif clock.is_night:
        day_note.text = "NIGHT: employees chase you if they see you"
        day_note.add_theme_color_override("font_color", Color(1, 0.3, 0.3))
    else:
        var n: int = clock.days_until_hunt()
        var next_week: int = clock.week() + (0 if wd <= clock.hunt_day else 1)
        day_note.text = "Blood Night %s: %d employees" % ["tomorrow" if n == 1 else "in %d days" % n, hunt.count_for_week(next_week)]
        day_note.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))

# The bag: a grid of squares in the same green look as the build bar (5 across, at least 7 rows
# like a Fallout inventory). Tap a square to select it; the name and the buttons for it show under
# the grid: Eat / Put down for food, Place / Dismantle for furniture, Select for a seed.
func _make_bag_ui(layer: CanvasLayer) -> void:
    bag_panel = PanelContainer.new()
    bag_panel.visible = false
    var sb = StyleBoxFlat.new()
    sb.bg_color = Color(0.02, 0.2, 0.08, 0.8)
    sb.border_color = GREEN
    sb.set_border_width_all(3)
    sb.set_content_margin_all(12)
    bag_panel.add_theme_stylebox_override("panel", sb)
    layer.add_child(bag_panel)
    _place(bag_panel, 1, 0, 1, 0, -20 - sm_r, 20 + sm_t, -20 - sm_r, 20 + sm_t)
    bag_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    var box = VBoxContainer.new()
    box.add_theme_constant_override("separation", 6)
    bag_panel.add_child(box)

    var head = HBoxContainer.new()
    var title = Label.new()
    title.text = "INVENTORY"
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.add_theme_font_size_override("font_size", 26)
    title.add_theme_color_override("font_color", GREEN)
    head.add_child(title)
    head.add_child(_green_btn("X", 56, 44, _toggle_bag))
    box.add_child(head)

    bag_scroll = ScrollContainer.new()
    bag_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    bag_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    var vp = get_viewport().get_visible_rect().size
    var rows_h = 7.0 * BAG_SLOT + 6.0 * 6.0
    bag_scroll.custom_minimum_size = Vector2(5.0 * BAG_SLOT + 4.0 * 6.0 + 14.0, clampf(vp.y - 400.0 - sm_t - sm_b, 200.0, rows_h))
    box.add_child(bag_scroll)
    bag_grid = GridContainer.new()
    bag_grid.columns = 5
    bag_grid.add_theme_constant_override("h_separation", 6)
    bag_grid.add_theme_constant_override("v_separation", 6)
    bag_scroll.add_child(bag_grid)

    bag_info = Label.new()
    bag_info.add_theme_font_size_override("font_size", 20)
    bag_info.add_theme_color_override("font_color", GREEN)
    bag_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    bag_info.custom_minimum_size = Vector2(5.0 * BAG_SLOT + 4.0 * 6.0, 0)
    box.add_child(bag_info)
    bag_actions = HBoxContainer.new()
    bag_actions.add_theme_constant_override("separation", 8)
    box.add_child(bag_actions)
    bag_mats = Label.new()
    bag_mats.add_theme_font_size_override("font_size", 17)
    bag_mats.add_theme_color_override("font_color", Color(0.55, 0.85, 0.65))
    box.add_child(bag_mats)

func _refresh_bag() -> void:
    if bag_grid == null:
        return
    for c in bag_grid.get_children():
        bag_grid.remove_child(c)
        c.queue_free()
    var entries: Array = []
    for item in stats.bag:
        entries.append(["food", str(item), int(stats.bag[item])])
    for fr in stats.seeds:
        entries.append(["seed", str(fr), int(stats.seeds[fr])])
    for t in stats.furn:
        entries.append(["furn", str(t), int(stats.furn[t])])
    var still_there = false
    for e in entries:
        if "%s|%s" % [e[0], e[1]] == bag_sel:
            still_there = true
    if not still_there:
        bag_sel = ""
    var total = maxi(35, int(ceil(entries.size() / 5.0)) * 5)
    for i in total:
        var sq = Control.new()
        sq.set_script(SLOT)
        sq.custom_minimum_size = Vector2(BAG_SLOT, BAG_SLOT)
        if i < entries.size():
            var kind_s = str(entries[i][0])
            var key_s = str(entries[i][1])
            sq.kind = kind_s
            sq.key = key_s
            sq.count = int(entries[i][2])
            sq.selected = ("%s|%s" % [kind_s, key_s]) == bag_sel
            sq.marked = kind_s == "seed" and stats.sel_seed == key_s
            sq.picked.connect(func(): _bag_select(kind_s, key_s))
        bag_grid.add_child(sq)
    var m: Dictionary = stats.mats
    bag_mats.text = "Wood %d   Nails %d   Screws %d   Fabric %d   Glass %d" % [m.wood, m.nails, m.screws, m.fabric, m.glass]
    _refresh_bag_actions()

func _bag_select(kind: String, key: String) -> void:
    bag_sel = "%s|%s" % [kind, key]
    _refresh_bag()

func _refresh_bag_actions() -> void:
    for c in bag_actions.get_children():
        bag_actions.remove_child(c)
        c.queue_free()
    if bag_sel == "":
        bag_info.text = "Tap a square"
        return
    var parts = bag_sel.split("|")
    var kind = parts[0]
    var key = parts[1]
    if kind == "food":
        var fx: Dictionary = STATS.ITEMS.get(key, {})
        var bits = PackedStringArray()
        for k in fx:
            bits.append("+%d %s" % [int(fx[k]), k])
        bag_info.text = "%s x%d   %s" % [key.to_upper(), int(stats.bag.get(key, 0)), "  ".join(bits)]
        var verb = STATS.verb_of(key)
        bag_actions.add_child(_green_btn(verb, 110, 52, func(): stats.use_item(key)))
        bag_actions.add_child(_green_btn("Put down", 150, 52, func(): _start_decor(key)))
    elif kind == "furn":
        bag_info.text = "%s x%d" % [key.replace("_", " ").to_upper(), int(stats.furn.get(key, 0))]
        bag_actions.add_child(_green_btn("Place", 110, 52, func(): _place_from_bag(key)))
        bag_actions.add_child(_green_btn("Dismantle", 150, 52, func(): stats.dismantle_bag(key)))
    else:
        bag_info.text = "%s SEED x%d" % [key.to_upper(), int(stats.seeds.get(key, 0))]
        bag_actions.add_child(_green_btn("Select", 110, 52, func(): stats.select_seed(key)))

func _toggle_bag() -> void:
    bag_panel.visible = not bag_panel.visible
    if bag_panel.visible:
        mark_panel.visible = false

# ---- Markers -------------------------------------------------------------------------------
# Mark button (or M on PC): pick an icon (house = base, chicken = food, star = anything), press
# Place here and the marker appears on the compass with the distance to it. X removes one.
func _make_mark_ui(layer: CanvasLayer) -> void:
    mark_panel = PanelContainer.new()
    mark_panel.visible = false
    var sb = StyleBoxFlat.new()
    sb.bg_color = Color(0.02, 0.2, 0.08, 0.8)
    sb.border_color = GREEN
    sb.set_border_width_all(3)
    sb.set_content_margin_all(12)
    mark_panel.add_theme_stylebox_override("panel", sb)
    layer.add_child(mark_panel)
    _place(mark_panel, 1, 0, 1, 0, -20 - sm_r, 20 + sm_t, -20 - sm_r, 20 + sm_t)
    mark_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    var inner_w = 5.0 * BAG_SLOT + 4.0 * 6.0
    var box = VBoxContainer.new()
    box.add_theme_constant_override("separation", 8)
    mark_panel.add_child(box)

    var head = HBoxContainer.new()
    var title = Label.new()
    title.text = "MARKERS"
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.add_theme_font_size_override("font_size", 26)
    title.add_theme_color_override("font_color", GREEN)
    head.add_child(title)
    head.add_child(_green_btn("X", 56, 44, _toggle_mark))
    box.add_child(head)

    var pick = HBoxContainer.new()
    pick.add_theme_constant_override("separation", 8)
    pick.custom_minimum_size = Vector2(inner_w + 14.0, 0)
    box.add_child(pick)
    for k in MS.KINDS:
        var t = Control.new()
        t.set_script(MTILE)
        t.kind = k
        t.selected = (k == mark_kind)
        t.custom_minimum_size = Vector2((inner_w + 14.0 - 16.0) / 3.0, 92)
        t.picked.connect(func(): _pick_mark_kind(k))
        pick.add_child(t)
        mark_tiles[k] = t

    box.add_child(_green_btn("Place here", inner_w + 14.0, 60, _place_marker))

    var scroll = ScrollContainer.new()
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    var vp = get_viewport().get_visible_rect().size
    scroll.custom_minimum_size = Vector2(inner_w + 14.0, clampf(vp.y - 420.0 - sm_t - sm_b, 90.0, 260.0))
    box.add_child(scroll)
    mark_list = VBoxContainer.new()
    mark_list.add_theme_constant_override("separation", 6)
    mark_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(mark_list)
    _rebuild_mark_list()

func _toggle_mark() -> void:
    mark_panel.visible = not mark_panel.visible
    if mark_panel.visible:
        bag_panel.visible = false

func _pick_mark_kind(k: String) -> void:
    mark_kind = k
    for t in mark_tiles:
        mark_tiles[t].selected = (t == k)

func _place_marker() -> void:
    var k: String = mark_kind
    mark_count[k] = int(mark_count.get(k, 0)) + 1
    var m = {"pos": player.global_position, "kind": k, "name": "%s %d" % [MS.NAMES[k].capitalize(), mark_count[k]]}
    compass.markers.append(m)
    _rebuild_mark_list()
    _toast("%s marked" % m["name"])

func _remove_marker(m: Dictionary) -> void:
    compass.markers.erase(m)
    _rebuild_mark_list()

func _clear_markers() -> void:
    compass.markers.clear()
    mark_count.clear()
    _rebuild_mark_list()

func _rebuild_mark_list() -> void:
    for ch in mark_list.get_children():
        ch.queue_free()
    mark_rows.clear()
    if compass.markers.is_empty():
        var l = Label.new()
        l.text = "No markers yet."
        l.add_theme_font_size_override("font_size", 18)
        l.add_theme_color_override("font_color", Color(0.55, 0.85, 0.65))
        mark_list.add_child(l)
        return
    for m in compass.markers:
        var row = HBoxContainer.new()
        row.add_theme_constant_override("separation", 8)
        var ic = Control.new()
        ic.custom_minimum_size = Vector2(36, 36)
        ic.draw.connect(func(): MS.draw(ic, m["kind"], ic.size * 0.5, 15.0, MS.ORANGE, Color(0.02, 0.2, 0.08)))
        row.add_child(ic)
        var lb = Label.new()
        lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        lb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        lb.add_theme_font_size_override("font_size", 20)
        lb.add_theme_color_override("font_color", GREEN)
        row.add_child(lb)
        row.add_child(_green_btn("X", 50, 40, func(): _remove_marker(m)))
        mark_list.add_child(row)
        mark_rows.append([m, lb])
    _update_mark_labels()

func _update_mark_labels() -> void:
    for r in mark_rows:
        r[1].text = "%s  ·  %s" % [r[0]["name"], compass._dist_text(compass.distance_to(r[0]["pos"]))]

func _place_from_bag(t: String) -> void:
    decor.stop()
    builder.select(t)
    bag_panel.visible = false

# Take a food item out of the bag and put it on a table, shelf or inside an open fridge.
func _start_decor(item: String) -> void:
    builder.active = false
    bag_panel.visible = false
    decor.start(item)

# One card per dismantled piece, top right: what you got. Fades after about 3 seconds.
func _on_gained(piece: String, mats: Dictionary, extra: String = "") -> void:
    var parts = PackedStringArray()
    for k in mats:
        if int(mats[k]) > 0:
            parts.append("+%d %s" % [int(mats[k]), k])
    var text: String = "%s\n%s" % [piece.capitalize(), "  ".join(parts)]
    if extra != "":
        text += "\n" + extra
    _show_card(text)

# Every message (picked up, aim at furniture, locked, ate...) is the same green card, top right.
func _toast(msg: String) -> void:
    if msg.strip_edges() == "":
        return
    _show_card(msg)

func _show_card(text: String) -> void:
    var card = PanelContainer.new()
    card.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var l = Label.new()
    l.text = text
    l.add_theme_font_size_override("font_size", 22)
    l.add_theme_color_override("font_color", GREEN)
    l.custom_minimum_size = Vector2(300, 0)
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    card.add_child(l)
    # Keep clear of the Bag panel, which sits in the same corner.
    var panel_open: bool = bag_panel.visible or mark_panel.visible
    gain_box.offset_right = (-440.0 if panel_open else -20.0) - sm_r
    gain_box.offset_left = gain_box.offset_right
    gain_box.offset_top = (190.0 if panel_open else 90.0) + sm_t   # beside the Bag it would run into the compass
    gain_box.offset_bottom = gain_box.offset_top
    # At most 4 cards at once: the oldest goes first, so they never pile down the screen.
    while gain_box.get_child_count() >= 4:
        var old = gain_box.get_child(0)
        gain_box.remove_child(old)
        old.queue_free()
    gain_box.add_child(card)
    var tw = card.create_tween()
    tw.tween_interval(2.6)
    tw.tween_property(card, "modulate:a", 0.0, 0.5)
    tw.tween_callback(card.queue_free)

func _ray_target():
    var cam: Camera3D = player.cam
    var space = get_world_3d().direct_space_state
    var sh = SphereShape3D.new()
    sh.radius = 0.45
    var q = PhysicsShapeQueryParameters3D.new()
    q.shape = sh
    q.exclude = [player.get_rid()]
    for d in [0.8, 1.6, 2.4, 3.2]:
        q.transform = Transform3D(Basis(), cam.global_position - cam.global_transform.basis.z * d)
        var best = null
        var best_rank = 0
        for r in space.intersect_shape(q, 16):
            var c = r.get("collider")
            if c == null:
                continue
            var rank = _rank(c)
            if rank > best_rank:
                best = c
                best_rank = rank
        if best != null:
            return best
    return null

# What wins when several things are under the crosshair: food on a table beats the
# table, a switch/fridge beats plain furniture.
func _rank(c) -> int:
    if c.has_meta("item"):
        return 4
    if c.has_meta("interact"):
        return 2
    if c.has_meta("furn"):
        return 1
    return 0

func _prompt_for(c) -> String:
    cur_hint = ""
    if c == null:
        return ""
    if c.has_meta("item"):
        var f = str(c.get_meta("item"))
        return "%s - Grab or %s" % [f, STATS.verb_of(f)]
    var hint = ""
    if c.has_meta("interact"):
        if str(c.get_meta("interact")) == "plant":
            hint = FARM.hint(c, stats)
        else:
            hint = GD.use_hint(c)
        cur_hint = hint
    if c.has_meta("furn"):
        var t = str(c.get_meta("furn"))
        var learn = ""
        if not stats.known.has(t):
            learn = "  (%d/%d to learn)" % [int(stats.dismantled.get(t, 0)), GD.learn_needed(t)]
        var acts = "Grab or Dismantle"
        if hint != "":
            acts = hint + ", Grab or Dismantle"
        return "%s - %s%s" % [t.capitalize(), acts, learn]
    if hint != "":
        return "%s: %s" % [str(c.get_meta("label", "")), hint]
    return ""

func _physics_process(_d: float) -> void:
    looked = _ray_target()
    if decor.active:
        prompt.text = decor.status()
        prompt.modulate = GREEN
    else:
        prompt.text = "" if (builder.active or player.pose != "") else _prompt_for(looked)
        prompt.modulate = Color(1, 1, 1)
    _update_actions()

func _grab() -> void:
    if looked == null or not is_instance_valid(looked):
        _toast("Nothing to grab")
        return
    if looked.has_meta("item"):
        stats.add_item(str(looked.get_meta("item")))
    elif looked.has_meta("furn"):
        var t = str(looked.get_meta("furn"))
        var loot = _loot(looked)
        var up: String = FARM.uproot(looked, stats)
        builder.forget(looked)
        stats.add_furn(t)
        _toast("%s picked up%s%s. Open Bag to place or dismantle it." % [t, (" with %d food items" % loot) if loot > 0 else "", (" (" + up + ")") if up != "" else ""])
    store.mark_removed(looked)
    store.drop_decor(looked)
    looked.queue_free()
    looked = null

# Lock / unlock the door you aim at (L on PC).
func _lock() -> void:
    if looked == null or not is_instance_valid(looked) or not looked.has_meta("lockable"):
        _toast("Aim at a door to lock it")
        return
    _toast(GD.door_lock(looked))

func _dismantle() -> void:
    if looked == null or not is_instance_valid(looked) or not looked.has_meta("furn"):
        _toast("Aim at furniture to dismantle it")
        return
    var t = str(looked.get_meta("furn"))
    var loot = _loot(looked)
    var up: String = FARM.uproot(looked, stats)
    builder.forget(looked)
    store.mark_removed(looked)
    looked.queue_free()
    looked = null
    var extra = ""
    if loot > 0:
        extra = "+%d food items" % loot
    if up != "":
        extra = (extra + "  (" + up + ")").strip_edges()
    stats.dismantle(t, extra)   # the green card top right says it all, no second red message

# Flip a lamp, TV, screen, light switch or fridge door.
func _use() -> void:
    if player.pose != "":
        player.stand_up()   # E while sitting / lying gets you up
        return
    if looked != null and is_instance_valid(looked) and looked.has_meta("item") and not builder.active and not decor.active:
        var food = str(looked.get_meta("item"))
        if STATS.ITEMS.has(food):
            store.mark_removed(looked)
            store.drop_decor(looked)
            looked.queue_free()
            looked = null
            stats.add_item(food)
            stats.use_item(food)   # eats it: the toast says what you ate
        return
    if looked == null or not is_instance_valid(looked) or not looked.has_meta("interact"):
        _toast("Nothing to use here")
        return
    var ik = str(looked.get_meta("interact"))
    if ik == "sit" or ik == "lie":
        _pose_on(looked, ik)
        return
    if str(looked.get_meta("interact")) == "plant":
        _toast(FARM.use(looked, stats))
        store.remember_plants(looked)
        return
    _toast(GD.interact(looked))
    store.remember_state(looked)

# Food standing on or inside a piece of furniture goes into your bag with it.
func _loot(node: Node) -> int:
    var n = 0
    for ch in node.get_children():
        if ch.has_meta("item"):
            stats.add_item(str(ch.get_meta("item")))
            store.mark_removed(ch)
            store.drop_decor(ch)
            n += 1
        elif ch.get_child_count() > 0:
            n += _loot(ch)
    return n

func _input(e: InputEvent) -> void:
    if e is InputEventScreenTouch and e.pressed:
        for tb in touch_btns:
            var b: Control = tb[0]
            if b.is_visible_in_tree() and b.get_global_rect().has_point(e.position):
                tb[1].call()
                var tw = b.create_tween()
                b.self_modulate = Color(1.7, 1.7, 1.7)
                tw.tween_property(b, "self_modulate", Color(1, 1, 1), 0.15)
                get_viewport().set_input_as_handled()
                return

func _unhandled_key_input(e: InputEvent) -> void:
    if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_E:
        _use()
    elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_L:
        _lock()
    elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_M and not builder.active and not decor.active:
        _toggle_mark()
    elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F5:
        _open_save_dialog()
    elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE and builder.active:
        builder.toggle_build()
    elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE and decor.active:
        decor.stop()
    # Rotation panel on PC: T spins (hold to keep spinning), G next axis (again = reverse), V reset.
    elif e is InputEventKey and e.pressed and e.keycode == KEY_T and _spin_target() != null:
        _spin_arrow()
    elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_G and _spin_target() != null:
        _spin_target().spin.next_axis()
    elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_V and _spin_target() != null:
        _spin_reset()

func _sleep() -> void:
    if stats.sleeping:
        stats.sleeping = false
        return
    if stats.sleep > 90.0:
        _toast("Not tired enough")
        return
    if player.pose != "lie":
        var bed = _nearest_bed()
        if bed == null:
            _toast("Find a bed and stand next to it")
            return
        _pose_on(bed, "lie")   # Sleep next to a bed: you lie down on it first
    stats.sleeping = true
    sleep_origin = player.global_position
    _toast("Sleeping... tap Wake up, or move, to get up")

func _nearest_bed():
    var best = null
    var bd = 3.5
    for b in get_tree().get_nodes_in_group("bed"):
        var d = b.global_position.distance_to(player.global_position)
        if d <= bd:
            bd = d
            best = b
    return best

# Sit on a chair / sofa / stool or lie on a bed: the camera drops to eye height there (see player.gd start_pose).
func _pose_on(node: Node, kind: String) -> void:
    var piece = str(node.get_meta("furn", ""))
    if not GD.SIZE.has(piece):
        return
    var floor_y: float = node.global_position.y - GD.SIZE[piece].y * 0.5
    var yaw: float = node.rotation.y + PI      # the seat's front (+z) is the way you look
    if kind == "sit" and GD.SEAT.has(piece):
        var s: Dictionary = GD.SEAT[piece]
        var lx: float = clampf(node.to_local(player.global_position).x, -float(s["w"]), float(s["w"]))
        var p: Vector3 = node.to_global(Vector3(lx, 0.0, float(s["z"])))
        p.y = floor_y
        player.start_pose("sit", p, yaw, float(s["h"]) + 0.72, 0.0, 2.0)
        _toast("Sitting. Tap Stand up, or move, to get up")
    elif kind == "lie" and GD.BED.has(piece):
        var b: Dictionary = GD.BED[piece]
        var p2: Vector3 = node.to_global(Vector3(0.0, 0.0, float(b["z"])))
        p2.y = floor_y
        player.start_pose("lie", p2, yaw, float(b["eye"]), 1.15, 1.3)
        _toast("Lying down. Tap Sleep to sleep, Stand up to get up")

# Death: everything is reset (bag, materials, meters, what you built, the mall itself - a new random map -, the clock) and you wake up somewhere random. There is no spawn point.
func _on_died() -> void:
    SAVE.current_id = ""   # a new run: saving now makes a new save and leaves the one you loaded alone
    builder.clear_all()
    builder.active = false
    decor.stop()
    _clear_markers()   # death resets everything, markers too
    player.stand_up(false)
    store.reset_world()
    clock.is_night = false
    clock.day = 1
    clock.t = 0.05
    clock._set_night(false)
    get_tree().call_group("sfx", "reset_audio")   # cut the night / hunt music and restart the day 1 music
    store.day = clock.week()
    FARM.world_time = 0.0
    stats.sleeping = false
    await _respawn_random()
    if hunt != null:
        hunt.scatter()
    _toast("%s died. Everything was reset." % stats.player_name)

# Put the player on free floor somewhere random on the (fixed size) map.
func _respawn_random() -> void:
    player.set_physics_process(false)
    player.velocity = Vector3.ZERO
    var spot = Vector3.ZERO
    var found = false
    for attempt in 12:
        var p = store.random_point(14.0)
        player.global_position = Vector3(p.x, 0.2, p.z)
        store.load_around(player.global_position)
        await get_tree().physics_frame
        await get_tree().physics_frame
        spot = _free_spot_near(player.global_position)
        if spot.y > -100.0:
            found = true
            break
    if found:
        player.global_position = spot
    player.velocity = Vector3.ZERO
    player.rotation.y = randf() * TAU
    player.set_physics_process(true)

# A bare patch of floor within 12 m of `c` (nothing in the way of a standing player), or y = -999.
func _free_spot_near(c: Vector3) -> Vector3:
    var space = get_world_3d().direct_space_state
    var shape = CapsuleShape3D.new()
    shape.radius = 0.5
    shape.height = 1.8
    for i in 40:
        var p = c + Vector3(randf_range(-12.0, 12.0), 0.0, randf_range(-12.0, 12.0))
        var rq = PhysicsRayQueryParameters3D.create(Vector3(p.x, 6.0, p.z), Vector3(p.x, -3.0, p.z))
        rq.collision_mask = 1
        var hit = space.intersect_ray(rq)
        if hit.is_empty() or absf(hit.position.y) > 0.3:
            continue   # not floor, or the top of a table or shelf
        var sq = PhysicsShapeQueryParameters3D.new()
        sq.shape = shape
        sq.collision_mask = 1
        sq.transform = Transform3D(Basis(), hit.position + Vector3(0, 1.0, 0))
        if space.intersect_shape(sq, 1).is_empty():
            return hit.position + Vector3(0, 0.05, 0)
    return Vector3(0, -999.0, 0)

func _process(delta: float) -> void:
    _update_day_ui()
    save_btn.visible = not (bag_panel.visible or mark_panel.visible)   # those panels sit in the same corner
    if mark_panel.visible:
        _update_mark_labels()
    var status_line: String = builder.status()
    hud.text = "%s  %s  %s%s\n%sWood %d  Nails %d  Screws %d\nFabric %d  Glass %d" % [stats.player_name, clock.time_string(), "NIGHT" if clock.is_night else "DAY", "  SLEEPING" if stats.sleeping else "", (status_line + "\n") if status_line != "" else "", stats.mats.wood, stats.mats.nails, stats.mats.screws, stats.mats.fabric, stats.mats.glass]
    meters_box.position.y = maxf(165.0 + sm_t, hud.position.y + hud.size.y + 10.0)   # bars follow the HUD text, never under it
    for k in bars:
        bars[k].value = stats.get(k)
        icons[k].set_low(float(stats.get(k)) < 25.0)
    _sync_build_ui()
    main_btns["Run"].active = player.running
    FARM.world_time += delta
    if stats.sleeping:
        FARM.world_time += delta * 6.0
    plant_t -= delta
    if plant_t <= 0.0:
        plant_t = 0.5
        for pb in get_tree().get_nodes_in_group("plantable"):
            FARM.refresh(pb)
    if stats.sleeping:
        clock.t = fmod(clock.t + delta * 6.0 / clock.day_length, 1.0)
        if player.pose != "lie":
            stats.sleeping = false
            _toast("You got up.")
    if toast_t > 0.0:
        toast_t -= delta
        if toast_t <= 0.0:
            toast_label.text = ""
