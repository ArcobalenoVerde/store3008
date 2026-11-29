extends Node3D
# The warehouse plot in the middle of the map (world_gen.gd drops one of these into every chunk
# within WAREHOUSE_RADIUS of the centre, so the racks line up from chunk to chunk).
# Long rows of tall steel racks, like the reference pictures:
#   - light grey steel posts, dark diamond-plate decks on 3 levels (2.4 m, 4.8 m, 7.2 m)
#   - ground level and decks hold pallets and heavy boxes (real pieces: grab / dismantle them)
#     and cardboard box stacks (scenery)
#   - every 24 m there is a gap in the ground level to cross from one aisle to the next
#   - one ramp per rack row leads up to the first deck (level 2); the higher decks are for the view
#   - a few ladders lean on the racks, yellow safety lines run along the aisles
# Everything fixed is merged into one mesh per chunk (cafeteria.gd's Batch).

const GD := preload("res://gamedata.gd")
const CAFE := preload("res://cafeteria.gd")

const ROW_Z := [-8.0, 0.0, 8.0]   # rack rows (local z), 8 m apart so they repeat across chunks
const DEPTH := 2.4                # rack depth
const BAY := 3.0                  # post spacing along the row
const BAYS := 8                   # bays per chunk (8 x 3 m = 24 m)
const DECKS := [2.4, 4.8, 7.2]    # top of each deck
const DECK_T := 0.14
const POST_H := 7.6
const RAMP_FROM := 0.0            # the ramp to level 2 runs from x = 0 ...
const RAMP_TO := 6.0              # ... up to x = 6 (bays 4 and 5), the deck carries on after it
const CROSS_BAY := 3              # ground level of this bay stays free: the way across the rows

const POST := Color(0.66, 0.67, 0.7)
const BEAM := Color(0.46, 0.48, 0.52)
const DECK := Color(0.17, 0.19, 0.21)
const CONCRETE := Color(0.5, 0.52, 0.54)
const LINE := Color(0.88, 0.72, 0.12)

var store            # world_gen.gd, set before add_child
var chunk = Vector2i.ZERO
var east_edge = false   # last chunk of the warehouse on the +x side: it draws the end posts
var prefix = ""

func _ready() -> void:
    add_to_group("warehouse")
    prefix = "wh_%d_%d" % [chunk.x, chunk.y]
    var rng = RandomNumberGenerator.new()
    rng.seed = (chunk.x * 73856093) ^ (chunk.y * 19349663) ^ int(store.world_seed) ^ 7919
    _build_frame()
    _build_ramps()
    _fill(rng)

# ---------------------------------------------------------------- fixed steel
func _build_frame() -> void:
    var b = CAFE.Batch.new()
    # Dark concrete floor over the white mall floor, with yellow lines along the aisles.
    b.box(Vector3(24, 0.02, 24), Vector3(0, 0.01, 0), CONCRETE, false)
    for rz in ROW_Z:
        for s in [-1.0, 1.0]:
            b.box(Vector3(24, 0.022, 0.1), Vector3(0, 0.011, rz + s * (DEPTH * 0.5 + 0.5)), LINE, false)
    var last_post = BAYS if east_edge else BAYS - 1   # the next chunk draws the shared post on the chunk edge
    for rz in ROW_Z:
        for i in range(0, last_post + 1):
            var x = -12.0 + BAY * i
            for s in [-1.0, 1.0]:
                b.box(Vector3(0.22, POST_H, 0.22), Vector3(x, POST_H * 0.5, rz + s * (DEPTH * 0.5 - 0.12)), POST)
        for li in DECKS.size():
            var y: float = DECKS[li]
            var segs: Array = [[-12.0, 12.0]]
            if li == 0:
                segs = [[-12.0, RAMP_FROM], [RAMP_TO, 12.0]]   # the ramp comes up through the first deck
            for sg in segs:
                var seg_len = float(sg[1]) - float(sg[0])
                var cx = (float(sg[0]) + float(sg[1])) * 0.5
                b.box(Vector3(seg_len, DECK_T, DEPTH), Vector3(cx, y - DECK_T * 0.5, rz), DECK)
                for s in [-1.0, 1.0]:
                    b.box(Vector3(seg_len, 0.2, 0.08), Vector3(cx, y - DECK_T - 0.1, rz + s * (DEPTH * 0.5 - 0.04)), BEAM, false)
    b.commit(self, GD._vertex_mat())

# One steel ramp per rack row, from the ground up to the first deck.
func _build_ramps() -> void:
    var run = RAMP_TO - RAMP_FROM
    var rise: float = DECKS[0]
    var ang = atan2(rise, run)
    var length = sqrt(run * run + rise * rise)
    var thick = 0.12
    var mat = StandardMaterial3D.new()
    mat.albedo_color = Color(0.24, 0.26, 0.29)
    mat.metallic = 0.4
    mat.roughness = 0.6
    var rail_mat = StandardMaterial3D.new()
    rail_mat.albedo_color = Color(0.78, 0.62, 0.1)
    for rz in ROW_Z:
        var body = StaticBody3D.new()
        # the TOP of the slab runs from (RAMP_FROM, 0) to (RAMP_TO, rise)
        body.position = Vector3((RAMP_FROM + RAMP_TO) * 0.5 + (thick * 0.5) * sin(ang), rise * 0.5 - (thick * 0.5) * cos(ang), rz)
        body.rotation.z = ang
        var mi = MeshInstance3D.new()
        var bm = BoxMesh.new()
        bm.size = Vector3(length, thick, DEPTH - 0.5)
        mi.mesh = bm
        mi.material_override = mat
        body.add_child(mi)
        var cs = CollisionShape3D.new()
        var bs = BoxShape3D.new()
        bs.size = Vector3(length, thick, DEPTH - 0.5)
        cs.shape = bs
        body.add_child(cs)
        for s in [-1.0, 1.0]:   # hand rails (to look at, you walk through them)
            var rail = MeshInstance3D.new()
            var rm = BoxMesh.new()
            rm.size = Vector3(length, 0.05, 0.05)
            rail.mesh = rm
            rail.material_override = rail_mat
            rail.position = Vector3(0, 0.95, s * (DEPTH * 0.5 - 0.25))
            body.add_child(rail)
        add_child(body)

# ---------------------------------------------------------------- what stands on the racks
func _fill(rng: RandomNumberGenerator) -> void:
    var cb = CAFE.Batch.new()   # cardboard
    var surfaces: Array = [0.0, DECKS[0], DECKS[1], DECKS[2]]
    for ri in ROW_Z.size():
        var rz: float = ROW_Z[ri]
        for i in BAYS:
            for j in 2:
                for lv in 4:
                    # always draw the same random numbers, so a bay looks the same after you leave and come back
                    var chance = rng.randf()
                    var kind = rng.randf()
                    var jx = rng.randf_range(-0.15, 0.15)
                    var jz = rng.randf_range(-0.25, 0.25)
                    var turn = rng.randi() % 2
                    var w = rng.randf_range(0.7, 1.0)
                    var d = rng.randf_range(0.55, 0.85)
                    var h = rng.randf_range(0.45, 0.8)
                    var shade = rng.randf_range(-0.07, 0.07)
                    var second = rng.randf() < 0.4
                    var wrapped = rng.randf() < 0.12
                    if lv == 0 and (i == CROSS_BAY or i == CROSS_BAY + 1 or i == CROSS_BAY + 2):
                        continue   # crossing + the ramp
                    if lv == 1 and (i == CROSS_BAY + 1 or i == CROSS_BAY + 2 or (i == CROSS_BAY + 3 and j == 0)):
                        continue   # the ramp comes up through here, and its top must stay clear
                    if chance > (0.5 if lv == 0 else 0.42):
                        continue
                    var x = -12.0 + BAY * i + 0.75 + 1.5 * j + jx
                    var z = rz + jz
                    var y: float = surfaces[lv]
                    if kind < 0.34:
                        var piece = "heavy_box" if kind < 0.16 else "pallet"
                        var uid = "%s_%d_%d_%d_%d" % [prefix, ri, i, j, lv]
                        if store.removed.has(uid):
                            continue
                        var body = GD.make_piece(piece)
                        body.position = Vector3(x, y + GD.SIZE[piece].y * 0.5, z)
                        body.rotation.y = turn * PI * 0.5
                        body.set_meta("uid", uid)
                        add_child(body)
                        store.apply_decor(body)
                    else:
                        var col = Color(0.62 + shade, 0.45 + shade, 0.26 + shade)
                        if wrapped:
                            col = Color(0.82, 0.82, 0.78)
                        cb.box(Vector3(w, h, d), Vector3(x, y + h * 0.5, z), col)
                        if second:
                            cb.box(Vector3(w * 0.8, h * 0.8, d * 0.8), Vector3(x + 0.05, y + h + h * 0.4, z), Color(0.58 + shade, 0.42 + shade, 0.24 + shade))
        # a few ladders leaning on the front of the rack
        for i in BAYS:
            var lr = rng.randf()
            if lr < 0.12 and i < CROSS_BAY:
                var uid2 = "%s_%d_lad%d" % [prefix, ri, i]
                if not store.removed.has(uid2):
                    var lad = GD.make_piece("ladder")
                    lad.position = Vector3(-12.0 + BAY * i + 1.5, GD.SIZE["ladder"].y * 0.5, rz + DEPTH * 0.5 + 0.1)
                    lad.set_meta("uid", uid2)
                    add_child(lad)
                    store.apply_decor(lad)
    cb.commit(self, GD._vertex_mat())
