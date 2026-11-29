extends Node3D
# Mall cafeteria, built to fill one whole 24 m chunk (world_gen.gd drops it into a few
# chunks). Back to front:
#   - kitchen: dark back wall, combi ovens, prep table, two drink fridges
#   - serving line: steel counter with hot pans, glass guard, marble pick-up ledge,
#     menu screens and a "to-go box" sign hanging from the hood
#   - dining hall: blue-grey floor with long white tables and white chairs
# restock() refills the food (called every morning).

const GD := preload("res://gamedata.gd")

const STEEL := Color(0.74, 0.76, 0.8)
const STEEL_D := Color(0.5, 0.52, 0.56)
const MARBLE := Color(0.92, 0.92, 0.94)
const MARBLE_SIDE := Color(0.5, 0.54, 0.5)
const DARK_WALL := Color(0.2, 0.21, 0.23)
const CARPET := Color(0.42, 0.44, 0.58)
const OVEN_GLASS := Color(0.1, 0.14, 0.16)
const TEAL := Color(0.2, 0.8, 0.9)

# Hot pans on the serving line: [food, colour of what is in the pan].
const PANS := [
    ["Fries", Color(0.97, 0.8, 0.3)], ["Chicken tenders", Color(0.8, 0.5, 0.2)],
    ["Meatballs", Color(0.45, 0.25, 0.15)], ["Mac & Cheese", Color(0.97, 0.72, 0.2)],
    ["Veggie medallions", Color(0.45, 0.5, 0.25)], ["Mashed potatoes", Color(0.95, 0.92, 0.78)],
]
const LEDGE := ["Burger", "Soda", "Water bottle", "Garlic toast", "Coffee", "Bread", "Burger", "Soda", "Energy bar", "Canned beans"]
const DRINKS := ["Soda", "Soda", "Milk", "Water bottle", "Juice", "Water bottle", "Cheese"]
const TABLE_ROWS := [1.0, 4.0, 7.0]
const TABLE_COLS := [-3.0, 3.0]

var store            # world_gen.gd, set before add_child
var chunk = Vector2i.ZERO
var turns = 0       # quarter turns, so cafeterias don't all face the same way
var holder: Node3D
var prefix = ""
var pickups: Array = []
var fridges: Array = []

# Collects boxes and cylinders into ONE vertex-coloured mesh plus one compound
# collider, so the whole fixed part of the cafeteria costs a single draw call.
class Batch:
    var verts = PackedVector3Array()
    var norms = PackedVector3Array()
    var cols = PackedColorArray()
    var idx = PackedInt32Array()
    var shapes: Array = []

    func box(size: Vector3, pos: Vector3, color: Color, solid: bool = true) -> void:
        var bm = BoxMesh.new()
        bm.size = size
        _append(bm.get_mesh_arrays(), pos, color)
        if solid:
            shapes.append([size, pos])

    func cyl(radius: float, height: float, pos: Vector3, color: Color, solid: bool = false) -> void:
        var cm = CylinderMesh.new()
        cm.top_radius = radius
        cm.bottom_radius = radius
        cm.height = height
        cm.radial_segments = 12
        cm.rings = 1
        _append(cm.get_mesh_arrays(), pos, color)
        if solid:
            shapes.append([Vector3(radius * 2.0, height, radius * 2.0), pos])

    func _append(arr: Array, pos: Vector3, color: Color) -> void:
        var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
        var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
        var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
        var base = verts.size()
        for i in v.size():
            verts.append(v[i] + pos)
            norms.append(n[i])
            cols.append(color)
        for i in ix:
            idx.append(i + base)

    func commit(parent: Node3D, mat: Material) -> void:
        var arrays = []
        arrays.resize(Mesh.ARRAY_MAX)
        arrays[Mesh.ARRAY_VERTEX] = verts
        arrays[Mesh.ARRAY_NORMAL] = norms
        arrays[Mesh.ARRAY_COLOR] = cols
        arrays[Mesh.ARRAY_INDEX] = idx
        var mesh = ArrayMesh.new()
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
        var mi = MeshInstance3D.new()
        mi.mesh = mesh
        mi.material_override = mat
        parent.add_child(mi)
        if shapes.size() > 0:
            var sb = StaticBody3D.new()
            for s in shapes:
                var cs = CollisionShape3D.new()
                var bs = BoxShape3D.new()
                bs.size = s[0]
                cs.shape = bs
                cs.position = s[1]
                sb.add_child(cs)
            parent.add_child(sb)

func _ready() -> void:
    add_to_group("cafeteria")
    prefix = "cafe_%d_%d" % [chunk.x, chunk.y]
    holder = Node3D.new()
    holder.rotation.y = turns * PI / 2.0
    add_child(holder)
    _build_static()
    _build_glass()
    _build_lights()
    _build_screens()
    _build_furniture()
    restock()

# ---------------------------------------------------------------- fixed geometry
func _build_static() -> void:
    var b = Batch.new()

    # Dining floor: blue-grey carpet with a thin marble trim.
    b.box(Vector3(14, 0.03, 9.5), Vector3(0, 0.015, 3.5), CARPET, false)
    b.box(Vector3(14.3, 0.045, 0.15), Vector3(0, 0.0225, -1.25), MARBLE, false)
    b.box(Vector3(14.3, 0.045, 0.15), Vector3(0, 0.0225, 8.25), MARBLE, false)
    b.box(Vector3(0.15, 0.045, 9.5), Vector3(-7.0, 0.0225, 3.5), MARBLE, false)
    b.box(Vector3(0.15, 0.045, 9.5), Vector3(7.0, 0.0225, 3.5), MARBLE, false)

    # Long marble divider between the queue and the tables.
    b.box(Vector3(10, 0.88, 1.0), Vector3(0, 0.44, -2.5), MARBLE_SIDE)
    b.box(Vector3(10.1, 0.06, 1.1), Vector3(0, 0.91, -2.5), MARBLE, false)

    # Back wall with a dark finish, kitchen side.
    b.box(Vector3(18, 3.2, 0.3), Vector3(0, 1.6, -11.6), DARK_WALL)

    # Serving line: steel counter, steel lip, marble pick-up ledge in front.
    b.box(Vector3(12, 0.9, 1.0), Vector3(0, 0.45, -7.0), STEEL)
    b.box(Vector3(12.1, 0.05, 1.1), Vector3(0, 0.925, -7.0), STEEL_D, false)
    b.box(Vector3(12, 0.9, 0.6), Vector3(0, 0.45, -6.2), MARBLE_SIDE)
    b.box(Vector3(12.1, 0.06, 0.7), Vector3(0, 0.93, -6.2), MARBLE, false)
    b.box(Vector3(12, 0.04, 0.06), Vector3(0, 0.78, -5.87), STEEL, false)   # tray rail
    for i in PANS.size():
        var x = -5.0 + i * 2.0
        b.box(Vector3(1.5, 0.04, 0.7), Vector3(x, 0.96, -7.0), STEEL_D, false)
        b.box(Vector3(1.4, 0.05, 0.6), Vector3(x, 0.985, -7.0), PANS[i][1], false)
    # Plate stacks at both ends of the ledge.
    for x in [-5.6, -5.25, 5.25, 5.6]:
        b.cyl(0.14, 0.3, Vector3(x, 1.11, -6.2), GD.PLATE)
    # Pillar with the light switch on its front.
    b.box(Vector3(0.3, 2.0, 0.3), Vector3(-6.4, 1.0, -6.2), STEEL)
    # Glass guard posts.
    for x in [-6.0, -3.0, 0.0, 3.0, 6.0]:
        b.box(Vector3(0.04, 0.8, 0.04), Vector3(x, 1.35, -7.3), STEEL, false)

    # Exhaust hood over the kitchen, on four posts, with the sign board on top.
    b.box(Vector3(13, 0.7, 2.2), Vector3(0, 3.1, -9.6), STEEL, false)
    for px in [-6.3, 6.3]:
        for pz in [-10.5, -8.7]:
            b.box(Vector3(0.12, 3.45, 0.12), Vector3(px, 1.725, pz), STEEL)
    b.box(Vector3(9, 1.6, 0.1), Vector3(0, 4.3, -8.9), DARK_WALL, false)

    # "Have leftovers?" board hanging from a rod off the hood.
    b.box(Vector3(0.06, 0.06, 1.6), Vector3(0, 2.75, -7.7), STEEL, false)
    b.box(Vector3(0.015, 0.4, 0.015), Vector3(-0.7, 2.55, -7.7), STEEL, false)
    b.box(Vector3(0.015, 0.4, 0.015), Vector3(0.7, 2.55, -7.7), STEEL, false)
    b.box(Vector3(2.0, 0.7, 0.04), Vector3(0, 2.0, -7.7), Color(0.82, 0.68, 0.4), false)

    # Combi ovens against the back wall, glass doors and teal control panels.
    for ox in [-5.0, -3.8, 3.8, 5.0]:
        b.box(Vector3(1.0, 2.0, 0.9), Vector3(ox, 1.0, -10.9), STEEL)
        b.box(Vector3(0.7, 1.0, 0.02), Vector3(ox, 0.95, -10.44), OVEN_GLASS, false)
        b.box(Vector3(0.22, 0.28, 0.02), Vector3(ox + 0.28, 1.65, -10.44), TEAL, false)
    # Prep table with plate stacks.
    b.box(Vector3(3.5, 0.9, 1.0), Vector3(0, 0.45, -10.7), STEEL)
    for x in [-1.1, -0.75, 1.0]:
        b.cyl(0.14, 0.4, Vector3(x, 1.1, -10.7), GD.PLATE)

    b.commit(holder, GD._vertex_mat())

    # Signs (text only): big name above the hood, the to-go box note.
    var title = Label3D.new()
    title.text = "CAFETERIA"
    title.font_size = 128
    title.pixel_size = 0.01
    title.modulate = Color(1.0, 0.85, 0.3)
    title.outline_size = 16
    title.position = Vector3(0, 4.3, -8.83)
    holder.add_child(title)
    var togo = Label3D.new()
    togo.text = "Have Leftovers?\nAsk for a to-go box here."
    togo.font_size = 28
    togo.pixel_size = 0.005
    togo.modulate = Color(0.2, 0.12, 0.05)
    togo.outline_size = 0
    togo.shaded = false
    togo.position = Vector3(0, 2.0, -7.675)
    holder.add_child(togo)

func _build_glass() -> void:
    var glass = MeshInstance3D.new()
    var gm = BoxMesh.new()
    gm.size = Vector3(12, 0.5, 0.03)
    glass.mesh = gm
    glass.position = Vector3(0, 1.3, -7.3)
    var mat = StandardMaterial3D.new()
    mat.albedo_color = Color(0.8, 0.92, 1.0, 0.2)
    mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    glass.material_override = mat
    holder.add_child(glass)

# ---------------------------------------------------------------- lights + switch
func _build_lights() -> void:
    var bulbs: Array = []
    # [position, range, energy]: dining hall, serving line, kitchen.
    for d in [[Vector3(0, 3.3, 3.5), 15.0, 0.8], [Vector3(0, 3.0, -6.0), 11.0, 0.9], [Vector3(0, 2.6, -9.8), 8.0, 0.6]]:
        var l = OmniLight3D.new()
        l.position = d[0]
        l.omni_range = float(d[1])
        l.light_energy = float(d[2])
        l.light_color = Color(1.0, 0.95, 0.85)
        l.set_meta("base", float(d[2]))
        l.add_to_group("store_lights")   # also dies at night, like the rest of the mall
        holder.add_child(l)
        bulbs.append(l)

    # White LED strip along the back wall.
    var strip = GD.glow_mesh(Vector3(13, 0.08, 0.08), Vector3(0, 2.2, -11.38), Color(0.85, 0.85, 0.85), Color(1.0, 1.0, 1.0), 2.5)
    holder.add_child(strip)

    # Wall switch on the pillar: turns the lights and the strip on and off.
    var sw = StaticBody3D.new()
    sw.position = Vector3(-6.4, 1.35, -6.035)
    var led = GD.glow_mesh(Vector3(0.12, 0.2, 0.03), Vector3.ZERO, Color(0.15, 0.3, 0.18), Color(0.3, 1.0, 0.4), 2.0)
    sw.add_child(led)
    var cs = CollisionShape3D.new()
    var bs = BoxShape3D.new()
    bs.size = Vector3(0.35, 0.4, 0.25)
    cs.shape = bs
    sw.add_child(cs)
    sw.set_meta("interact", "power")
    sw.set_meta("label", "Cafeteria lights")
    sw.set_meta("glows", [strip, led])
    sw.set_meta("bulbs", bulbs)
    sw.set_meta("uid", prefix + "_sw")
    holder.add_child(sw)
    var on = true
    if store.states.has(prefix + "_sw"):
        on = bool(store.states[prefix + "_sw"])
    GD.set_power(sw, on)

# ---------------------------------------------------------------- menu screens
func _build_screens() -> void:
    _screen(0, -3.9, 2.8, [[0.25, "PLANT BALLS\n8 pc   $8.99\n12 pc   $10.49\n16 pc   $11.99\n630 - 970 cal"]])
    _screen(1, 0.0, 3.4, [[0.25, "CHICKEN TENDERS\n3 pc   $9.99\n5 pc   $13.99\nMAC & CHEESE   $2.99\n490 cal"]])
    _screen(2, 4.1, 4.6, [
        [0.2, "Make a combo   $3.50\nSwedish Meatballs   $1.50\nPlant Balls   $1.50\nMacaroni & Cheese   $2.49\nVeggie Medallions   $3.49"],
        [2.4, "Vegetables   $2.49\nFrench Fries   $2.49\nMashed Potatoes   $2.49\nGarlic Toast   $0.99\nGarlic Toast (2)   $1.86"],
    ])

# cols = [[x offset from the screen's left edge, text], ...]
func _screen(n: int, x: float, w: float, cols: Array) -> void:
    var s = StaticBody3D.new()
    s.position = Vector3(x, 2.7, -8.43)
    var glow = GD.glow_mesh(Vector3(w, 1.2, 0.06), Vector3.ZERO, Color(0.82, 0.9, 1.0), Color(0.7, 0.85, 1.0), 0.9)
    s.add_child(glow)
    var cs = CollisionShape3D.new()
    var bs = BoxShape3D.new()
    bs.size = Vector3(w, 1.2, 0.2)
    cs.shape = bs
    s.add_child(cs)
    var labels: Array = []
    for col in cols:
        var l = Label3D.new()
        l.text = str(col[1])
        l.font_size = 32
        l.pixel_size = 0.005
        l.modulate = Color(0.08, 0.12, 0.3)
        l.outline_size = 0
        l.shaded = false
        l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
        l.position = Vector3(-w * 0.5 + float(col[0]), 0.0, 0.04)
        s.add_child(l)
        labels.append(l)
    var uid = "%s_scr%d" % [prefix, n]
    s.set_meta("interact", "power")
    s.set_meta("label", "Menu screen")
    s.set_meta("glows", [glow])
    s.set_meta("labels", labels)
    s.set_meta("uid", uid)
    holder.add_child(s)
    var on = true
    if store.states.has(uid):
        on = bool(store.states[uid])
    GD.set_power(s, on)

# ---------------------------------------------------------------- tables, chairs, fridges
func _build_furniture() -> void:
    var n = 0
    for tz in TABLE_ROWS:
        for tx in TABLE_COLS:
            n += 1
            _piece("cafe_table", Vector3(tx, 0.4, tz), 0.0, "t%d" % n)
            for k in 4:
                var cx: float = tx + (-0.6 if k % 2 == 0 else 0.6)
                var near_side = k < 2
                var cz: float = tz - 0.65 if near_side else tz + 0.65
                _piece("cafe_chair", Vector3(cx, 0.425, cz), 0.0 if near_side else PI, "c%d_%d" % [n, k])
    var i = 0
    for fx in [-6.9, 6.9]:
        i += 1
        var f = _piece("fridge", Vector3(fx, 0.9, -10.9), 0.0, "fr%d" % i)
        if f != null:
            fridges.append(f)
            var uid = str(f.get_meta("uid"))
            if store.states.has(uid):
                GD.set_fridge_open(f, bool(store.states[uid]))

func _piece(kind: String, pos: Vector3, yaw: float, tag: String) -> StaticBody3D:
    var uid = "%s_%s" % [prefix, tag]
    if store.removed.has(uid):
        return null
    var body = GD.make_piece(kind)
    body.position = pos
    body.rotation.y = yaw
    body.set_meta("uid", uid)
    holder.add_child(body)
    store.apply_decor(body)
    return body

# ---------------------------------------------------------------- food
# Refills the serving line, the ledge and the drink fridges. Food ids carry the day
# number, so what you took yesterday is back this morning.
func restock() -> void:
    for p in pickups:
        if is_instance_valid(p):
            p.queue_free()
    pickups.clear()
    var n = 0
    for i in PANS.size():
        var x = -5.0 + i * 2.0
        for k in 2:
            n += 1
            _spawn(str(PANS[i][0]), Vector3(x + (-0.35 if k == 0 else 0.35), 1.01, -7.0), n)
    for j in LEDGE.size():
        n += 1
        _spawn(str(LEDGE[j]), Vector3(-4.5 + j * 1.0, 0.96, -6.2), n)
    var fi = 0
    for f in fridges:
        fi += 1
        if is_instance_valid(f):
            GD.stock_fridge(f, "%s_f%d_d%d" % [prefix, fi, int(store.day)], store.removed, DRINKS)
            store.apply_decor(f)   # stock_fridge clears the shelves: put back what the player left there

func _spawn(food: String, pos: Vector3, n: int) -> void:
    var uid = "%s_p%d_d%d" % [prefix, n, int(store.day)]
    if store.removed.has(uid):
        return
    var it = GD.make_food(food)
    it.position = pos
    it.rotation.y = fmod(n * 1.7, TAU)
    it.set_meta("uid", uid)
    holder.add_child(it)
    pickups.append(it)
