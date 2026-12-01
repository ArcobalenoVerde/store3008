extends Node3D
# Fallout 4-style snapping. You can build any piece you can afford (materials), or place
# furniture you are carrying. You can only build pieces you know
# (floors and walls from the start, the rest by dismantling furniture).

const GD := preload("res://gamedata.gd")
const FARM := preload("res://farming.gd")
const SPIN := preload("res://spin.gd")
const CELL := 4.0
const WALL_H := 3.0
const REACH := 10.0
const SNAP_RANGE := 7.0   # aim within this many metres of a piece you built and new floors / walls / ceilings snap to it

signal message(text)
signal list_changed   # the list of pieces you can build / place changed (the build bar redraws)

var cam: Camera3D
var stats
var active = false
var names: Array = []
var idx = 0
var rot_step = 0
var cur_rot = 0
var spin = SPIN.new()    # the rotation panel (spin.gd): axis, direction and angles for furniture you place
var _spin_piece = ""
var cur_tag = ""         # the spin angles as text, part of the key so the same spot can hold differently turned pieces
var ghost: MeshInstance3D
var ghost_mat: StandardMaterial3D
var placed = {}
var cur_xform = Transform3D()
var cur_valid = false
var cur_fit = false      # a glass window is aimed at the hole of a window wall
var cur_free = false     # a floor / wall / ceiling is placed freely (nothing of yours is near), otherwise it snaps to your build
var cur_hit = false      # the crosshair is on something solid
var cur_normal = Vector3.UP
var cur_collider = null   # what the crosshair is on

func _ready() -> void:
    ghost = MeshInstance3D.new()
    ghost_mat = StandardMaterial3D.new()
    ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    ghost.material_override = ghost_mat
    ghost.visible = false
    add_child(ghost)

func current() -> String:
    return str(names[idx]) if idx < names.size() else ""

func refresh() -> void:
    if stats == null:
        return
    var keep = current()
    names = GD.ORDER.filter(func(p): return stats.known.has(p) or int(stats.furn.get(p, 0)) > 0)
    idx = maxi(0, names.find(keep))
    _refresh_ghost()
    list_changed.emit()

func select(piece: String) -> void:
    active = true
    refresh()
    idx = maxi(0, names.find(piece))
    _refresh_ghost()

func status() -> String:
    if not active:
        return ""
    var p = current()
    if p == "":
        return "BUILD: nothing to build yet. Dismantle furniture to learn how."
    if p == "glass_window" and not cur_fit:
        return "BUILD: glass_window  needs %s. Aim at a window wall" % GD.text_of(GD.COST[p])
    var mode = ""
    if _is_structure(p):
        if cur_free and not cur_hit:
            mode = "  - aim at the ground"
        else:
            mode = "  - free (R turns it)" if cur_free else "  - snapped to your build"
    var have = int(stats.furn.get(p, 0))
    if have > 0:
        return "BUILD: %s (in bag: %d)%s" % [p, have, mode]
    return "BUILD: %s  needs %s%s" % [p, GD.text_of(GD.COST[p]), mode]

func toggle_build() -> void:
    active = not active
    refresh()

func next_piece() -> void:
    if names.size() > 0:
        idx = (idx + 1) % names.size()
        _refresh_ghost()

func prev_piece() -> void:
    if names.size() > 0:
        idx = (idx - 1 + names.size()) % names.size()
        _refresh_ghost()

func select_index(i: int) -> void:
    if i >= 0 and i < names.size():
        idx = i
        _refresh_ghost()

# True when the crosshair is on something you built or placed (so Remove makes sense).
func can_remove() -> bool:
    if not active or cam == null:
        return false
    var c = _ray().get("collider")
    return c != null and c.has_meta("key")

func rotate_piece() -> void:
    rot_step = (rot_step + 1) % 4

# The rotation panel (arrow, X / Y / Z, Reset) is for furniture that stands free: not for floors, walls and stairs
# (they snap to the grid) and not for doors / glass panes (they fit into a hole).
func spin_ok() -> bool:
    var p = current()
    return active and p != "" and GD.PARTS.has(p) and p != "door" and p != "glass_window"

# Reset: back to the starting angle (no spin, no quarter turns).
func reset_spin() -> void:
    spin.reset()
    rot_step = 0

func _refresh_ghost() -> void:
    var p = current()
    if p == "":
        return
    if p != _spin_piece:
        _spin_piece = p
        spin.reset()   # a new piece starts at its starting angle
    # Show the real shape of the piece (tinted green / red) instead of a plain box.
    if GD.PARTS.has(p):
        ghost.mesh = GD._merged(p)
    elif GD.STRUCT.has(p):
        ghost.mesh = GD._merge_parts(p, GD.STRUCT[p])
    else:
        var m = BoxMesh.new()
        m.size = GD.SIZE[p]
        ghost.mesh = m

func _ray() -> Dictionary:
    var from = cam.global_position
    var to = from - cam.global_transform.basis.z * REACH
    var q = PhysicsRayQueryParameters3D.create(from, to)
    q.exclude = [cam.get_parent().get_rid()]
    return get_world_3d().direct_space_state.intersect_ray(q)

func _physics_process(_d: float) -> void:
    var piece = current()
    if not active or cam == null or piece == "":
        ghost.visible = false
        return
    ghost.visible = true
    var far = cam.global_position - cam.global_transform.basis.z * REACH
    var r = _ray()
    var p: Vector3 = r.get("position", far)
    cur_hit = not r.is_empty()
    cur_normal = r.get("normal", Vector3.UP)
    cur_collider = r.get("collider")
    cur_xform = _snap(p, piece)
    cur_valid = not placed.has(_key(piece, cur_xform)) and (piece != "glass_window" or cur_fit) and (not cur_free or cur_hit)
    var ok = int(stats.furn.get(piece, 0)) > 0 or stats.can_afford(GD.COST[piece])
    ghost.global_transform = cur_xform
    if piece == "door":
        ghost.scale = Vector3(GD.DOOR_W, GD.DOOR_H / 2.1, 1.0)   # the door model is 1 x 2.1 m
    else:
        ghost.scale = Vector3.ONE
    ghost_mat.albedo_color = Color(0.2, 1, 0.3, 0.45) if (cur_valid and ok) else Color(1, 0.2, 0.2, 0.45)

# The building pieces: floors, ceilings and walls (with or without holes).
func _is_structure(piece: String) -> bool:
    return piece == "floor" or piece == "half_floor" or piece == "quarter_floor" or piece == "ceiling" or piece == "stairs" or piece == "narrow_stairs" or GD.WALLS.has(piece)

func _snap(p: Vector3, piece: String) -> Transform3D:
    cur_fit = false
    cur_free = false
    cur_rot = 0
    cur_tag = ""
    if _is_structure(piece):
        return _snap_structure(p, piece)
    if piece == "door" and _door_hole(p) != null:
        return _door_hole(p)   # fitted into the hole of the door wall you aim at
    if piece == "glass_window":
        var wh = _window_hole(p)
        if wh != null:
            cur_fit = true
            return wh          # the pane fills the hole of the window wall you aim at
    var size: Vector3 = GD.SIZE[piece]
    var pos = Vector3(snappedf(p.x, 0.25), p.y + size.y / 2.0, snappedf(p.z, 0.25))
    cur_rot = rot_step
    if spin_ok():
        # Turned / tilted with the rotation panel: it turns around its middle and rests on what you aim at.
        cur_tag = "%d_%d_%d" % [roundi(spin.angles.x), roundi(spin.angles.y), roundi(spin.angles.z)]
        return spin.xform(AABB(-size * 0.5, size), rot_step * PI / 2.0, pos)
    return Transform3D(Basis(Vector3.UP, rot_step * PI / 2.0), pos)

# Floors, ceilings and walls. Near something you already built (SNAP_RANGE) they use THAT piece's
# grid (its position and direction), so they click onto it. With nothing of yours near, the first
# piece goes exactly where you aim, turned the way you look (R turns it a quarter).
func _snap_structure(p: Vector3, piece: String) -> Transform3D:
    var on_wall = _half_floor_on_wall(p, piece)
    if on_wall != null:
        return on_wall
    var best = null
    var best_d = 1e9
    var best_rot = 0
    for f in _frames_near(p):
        var t: Transform3D = f * _grid_snap(f.affine_inverse() * p, piece)
        var d = t.origin.distance_to(p)
        if d < best_d:
            best_d = d
            best = t
            best_rot = cur_rot
    if best != null:
        cur_rot = best_rot
        return best
    cur_free = true
    return _free_structure(p, piece)

# A half floor aimed at the TOP of a half wall lies on it: along the wall, on the side you aim at, level with the
# wall's top (on the cell grid, so more floors still snap to it). Rotate (R) puts it on the other side.
func _half_floor_on_wall(p: Vector3, piece: String):
    if piece != "half_floor" or not cur_hit or cur_normal.y < 0.7:
        return null
    var c = cur_collider
    if c == null or not is_instance_valid(c) or not c.has_meta("piece") or str(c.get_meta("piece")) != "half_wall":
        return null
    var wt: Transform3D = c.global_transform
    var b: Basis = wt.basis.orthonormalized()
    var side = 1.0 if (wt.affine_inverse() * p).z >= 0.0 else -1.0
    if rot_step % 2 == 1:
        side = -side
    var pos: Vector3 = wt.origin + b * Vector3(0, 0, side * 1.0)
    pos.y = wt.origin.y + GD.SIZE["half_wall"].y / 2.0 + GD.SIZE["half_floor"].y / 2.0
    cur_rot = rot_step % 2
    return Transform3D(b, pos)

# The piece goes where you aim, resting on the surface under the crosshair.
func _free_structure(p: Vector3, piece: String) -> Transform3D:
    var size: Vector3 = GD.SIZE[piece]
    var f = -cam.global_transform.basis.z
    var yaw = snappedf(atan2(-f.x, -f.z), PI / 12.0) + rot_step * PI / 2.0   # you look straight at the wall's face
    var y = _surface_y(p)
    var cy = y + size.y / 2.0
    if piece == "ceiling":
        cy = y + WALL_H - size.y / 2.0
    cur_rot = rot_step
    return Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, cy, p.z))

# Height of the surface to rest on: the aimed point if it faces up, else whatever is below it.
func _surface_y(p: Vector3) -> float:
    if cur_normal.y > 0.7:
        return p.y
    var from = p + cur_normal * 0.3 + Vector3(0, 0.2, 0)
    var q = PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -8.0, 0))
    q.exclude = [cam.get_parent().get_rid()]
    var r = get_world_3d().direct_space_state.intersect_ray(q)
    if r.is_empty():
        return p.y
    return r["position"].y

# The grid frames of the pieces you built within SNAP_RANGE of p: a Transform3D whose origin is a
# cell centre at the piece's ground level, with the piece's own direction. Several are returned when
# the piece does not say which cell it belongs to (a half floor covers half of two possible cells).
func _frames_near(p: Vector3) -> Array:
    var out: Array = []
    for k in placed:
        var body = placed[k]
        if not is_instance_valid(body) or not body.has_meta("piece"):
            continue
        var pc = str(body.get_meta("piece"))
        if not _is_structure(pc):
            continue
        var t: Transform3D = body.global_transform
        if t.origin.distance_to(p) > SNAP_RANGE:
            continue
        var b: Basis = t.basis.orthonormalized()
        var sz: Vector3 = GD.SIZE[pc]
        var y0 = t.origin.y - sz.y / 2.0
        if pc == "ceiling":
            y0 = t.origin.y - WALL_H + sz.y / 2.0
        var c = Vector3(t.origin.x, y0, t.origin.z)
        if pc == "floor" or pc == "ceiling" or pc == "stairs":
            out.append(Transform3D(b, c))
        elif pc == "quarter_floor":
            for qx in [-1.0, 1.0]:
                for qz in [-1.0, 1.0]:
                    out.append(Transform3D(b, c + b * Vector3(qx, 0, qz)))
        elif pc == "narrow_stairs":
            out.append(Transform3D(b, c + b * Vector3(1.0, 0, 0)))
            out.append(Transform3D(b, c + b * Vector3(-1.0, 0, 0)))
        elif pc == "narrow_wall":
            out.append(Transform3D(b, c + b * Vector3(1.0, 0, CELL * 0.5)))
            out.append(Transform3D(b, c + b * Vector3(-1.0, 0, CELL * 0.5)))
        elif pc == "half_floor":
            out.append(Transform3D(b, c + b * Vector3(0, 0, 1.0)))
            out.append(Transform3D(b, c + b * Vector3(0, 0, -1.0)))
        else:
            out.append(Transform3D(b, c + b * Vector3(0, 0, CELL * 0.5)))   # a wall stands on a cell edge
    return out

# The old grid snapping, in the local space of a frame (origin = a cell centre on the ground, axes = the grid).
func _grid_snap(q: Vector3, piece: String) -> Transform3D:
    var size: Vector3 = GD.SIZE[piece]
    var level = int(floor(q.y / WALL_H + 0.15))
    var base_y = level * WALL_H
    var pos = q
    var yaw = 0.0
    cur_rot = 0
    if piece == "floor":
        pos = Vector3(round(q.x / CELL) * CELL, base_y + size.y / 2.0, round(q.z / CELL) * CELL)
    elif piece == "half_floor":
        # Half a cell (4 x 2 m). Rotate (R) to cover the other half of the cell.
        var y = base_y + size.y / 2.0
        if rot_step % 2 == 1:
            pos = Vector3((floor(q.x / 2.0) + 0.5) * 2.0, y, round(q.z / CELL) * CELL)
            yaw = PI / 2.0
            cur_rot = 1
        else:
            pos = Vector3(round(q.x / CELL) * CELL, y, (floor(q.z / 2.0) + 0.5) * 2.0)
    elif piece == "quarter_floor":
        # A quarter of a cell (2 x 2 m): the four corners of the cell.
        pos = Vector3((floor(q.x / 2.0) + 0.5) * 2.0, base_y + size.y / 2.0, (floor(q.z / 2.0) + 0.5) * 2.0)
    elif piece == "stairs":
        # A whole cell. Rotate (R) turns the way they climb (the high end is the way you face).
        pos = Vector3(round(q.x / CELL) * CELL, base_y + size.y / 2.0, round(q.z / CELL) * CELL)
        yaw = rot_step * PI / 2.0
    elif piece == "narrow_stairs":
        # Half a cell wide (2 m), the full 4 m long. R turns it a quarter, four turns = the four ways up.
        var sy = base_y + size.y / 2.0
        if rot_step % 2 == 0:
            pos = Vector3((floor(q.x / 2.0) + 0.5) * 2.0, sy, round(q.z / CELL) * CELL)
        else:
            pos = Vector3(round(q.x / CELL) * CELL, sy, (floor(q.z / 2.0) + 0.5) * 2.0)
        yaw = rot_step * PI / 2.0
    elif piece == "ceiling":
        pos = Vector3(round(q.x / CELL) * CELL, base_y + WALL_H - size.y / 2.0, round(q.z / CELL) * CELL)
    else:
        # Walls (full, half, window and door walls) sit on the cell edges.
        var y = base_y + size.y / 2.0
        var fx = q.x / CELL
        var fz = q.z / CELL
        var ex = absf(fposmod(fx, 1.0) - 0.5)
        var ez = absf(fposmod(fz, 1.0) - 0.5)
        if ex < ez:
            pos = Vector3((floor(fx) + 0.5) * CELL, y, round(fz) * CELL)
            if piece == "narrow_wall":
                pos.z = (floor(q.z / 2.0) + 0.5) * 2.0   # half an edge: left or right half
            yaw = PI / 2.0
            cur_rot = 1
        else:
            pos = Vector3(round(fx) * CELL, y, (floor(fz) + 0.5) * CELL)
            if piece == "narrow_wall":
                pos.x = (floor(q.x / 2.0) + 0.5) * 2.0
    return Transform3D(Basis(Vector3.UP, yaw), pos)

# If the crosshair is on a door wall, the Transform3D that puts a door right in its hole (else null).
func _door_hole(_p: Vector3):
    var c = _ray().get("collider")
    if c == null or not c.has_meta("piece"):
        return null
    var wp = str(c.get_meta("piece"))
    if not wp.begins_with("door_wall"):
        return null
    var hx = 0.0
    if wp == "door_wall_left":
        hx = -1.2
    elif wp == "door_wall_right":
        hx = 1.2
    var t: Transform3D = c.global_transform
    return Transform3D(t.basis.orthonormalized(), t * Vector3(hx, -0.4, 0.0))

# If the crosshair is on a window wall, the Transform3D that puts a glass pane right in its hole (else null).
# The hole is 1.2 x 1.2 m, centred on the wall's height; in the middle, or on the left / right of the wall.
func _window_hole(_p: Vector3):
    var c = _ray().get("collider")
    if c == null or not c.has_meta("piece"):
        return null
    var wp = str(c.get_meta("piece"))
    if not wp.begins_with("window_wall"):
        return null
    var hx = 0.0
    if wp == "window_wall_left":
        hx = -1.2
    elif wp == "window_wall_right":
        hx = 1.2
    var t: Transform3D = c.global_transform
    return Transform3D(t.basis.orthonormalized(), t * Vector3(hx, 0.0, 0.0))

func _key(piece: String, t: Transform3D) -> String:
    var o = t.origin
    var k = "%s|%d|%d|%d|%d" % [piece, roundi(o.x * 10), roundi(o.y * 10), roundi(o.z * 10), cur_rot]
    if cur_tag != "":
        k += "|" + cur_tag
    return k

func place() -> void:
    var piece = current()
    if not active or piece == "" or not cur_valid:
        return
    if int(stats.furn.get(piece, 0)) > 0:
        stats.take_furn(piece)
    else:
        if not stats.can_afford(GD.COST[piece]):
            message.emit("Need: " + GD.text_of(GD.COST[piece]))
            return
        stats.pay(GD.COST[piece])
    var key = _key(piece, cur_xform)
    var body = GD.make_piece(piece)
    body.set_meta("key", key)
    body.set_meta("piece", piece)
    add_child(body)
    body.global_transform = cur_xform
    placed[key] = body

# Food you put down on a piece goes back to your bag when the piece does.
func _loot_items(node: Node) -> void:
    for ch in node.get_children():
        if ch.has_meta("item"):
            stats.add_item(str(ch.get_meta("item")))
        elif ch.get_child_count() > 0:
            _loot_items(ch)

# Death: everything you built is gone.
func clear_all() -> void:
    for k in placed:
        if is_instance_valid(placed[k]):
            placed[k].queue_free()
    placed.clear()

# ---- saving (save_manager.gd): every piece you built or placed, with its switch / door / plant state
# and the food standing on it ----
func to_save() -> Array:
    var out: Array = []
    for k in placed:
        var b = placed[k]
        if not is_instance_valid(b):
            continue
        var e = {"piece": str(b.get_meta("piece")), "key": str(k), "xform": b.global_transform}
        for m in ["on", "open", "locked", "angle"]:
            if b.has_meta(m):
                e[m] = b.get_meta(m)
        if b.has_meta("plants"):
            e["plants"] = FARM.state_of(b)
        var items: Array = []
        _collect_items(b, b, items)
        e["items"] = items
        out.append(e)
    return out

func _collect_items(root: Node, node: Node, out: Array) -> void:
    for ch in node.get_children():
        if ch.has_meta("item"):
            var n3 = ch as Node3D
            if n3 != null:
                out.append({"item": str(n3.get_meta("item")), "pos": n3.position, "yaw": n3.rotation.y, "rot": n3.rotation, "c": n3.get_parent() != root})
        elif ch.get_child_count() > 0:
            _collect_items(root, ch, out)

func from_save(arr: Array) -> void:
    clear_all()
    for e in arr:
        var piece = str(e.get("piece", ""))
        if not GD.SIZE.has(piece):
            continue   # a piece this version does not have
        var key = str(e["key"])
        var body = GD.make_piece(piece)
        body.set_meta("key", key)
        body.set_meta("piece", piece)
        add_child(body)
        body.global_transform = e["xform"]
        placed[key] = body
        for it in e.get("items", []):
            if not GD.FOOD.has(str(it["item"])):
                continue
            var parent: Node = body
            if bool(it["c"]):
                parent = body.get_node_or_null("Contents")
                if parent == null:
                    continue
            var f = GD.make_food(str(it["item"]))
            parent.add_child(f)
            f.position = it["pos"]
            if it.has("rot"):
                f.rotation = it["rot"]   # turned and tilted with the rotation panel
            else:
                f.rotation.y = float(it["yaw"])
        match str(body.get_meta("interact", "")):
            "power":
                if e.has("on"):
                    GD.set_power(body, bool(e["on"]))
            "fridge":
                GD.set_fridge_open(body, bool(e.get("open", false)), false)
            "door":
                GD.set_door_angle(body, float(e.get("angle", 0.0)))
                body.set_meta("open", bool(e.get("open", false)))
                if bool(e.get("locked", false)):
                    body.set_meta("locked", true)
                    GD._lock_light(body, true)
        if e.has("plants"):
            FARM.load_state(body, e["plants"])

func forget(node: Node) -> void:
    if node.has_meta("key"):
        placed.erase(node.get_meta("key"))

func remove() -> void:
    if not active or cam == null:
        return
    var c = _ray().get("collider")
    if c and c.has_meta("key"):
        var piece = str(c.get_meta("piece"))
        forget(c)
        c.queue_free()
        if GD.PARTS.has(piece):
            var up: String = FARM.uproot(c, stats)
            _loot_items(c)
            stats.add_furn(piece)
            message.emit("%s is back in your bag%s" % [piece, (" (" + up + ")") if up != "" else ""])
        else:
            var back = {}
            for k in GD.COST[piece]:
                back[k] = maxi(1, int(floor(GD.COST[piece][k] * 0.5)))
            stats.add_mats(back)
            message.emit("Removed %s, got back %s" % [piece, GD.text_of(back)])

func _unhandled_key_input(e: InputEvent) -> void:
    if e is InputEventKey and e.pressed and not e.echo:
        match e.keycode:
            KEY_B: toggle_build()
            KEY_Q: next_piece()
            KEY_R: rotate_piece()
            KEY_F: place()
            KEY_X: remove()
