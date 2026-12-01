extends Node3D
# "Put down" mode: take a food item out of the bag and stand it on the floor, a table, shelf,
# counter, any flat surface (display platforms, floors you built, tops of furniture), or inside
# an OPEN fridge (it snaps to a fridge shelf).
# The item is a normal grabbable food body, so you can Grab it back or Eat it from the world.
# Items put on mall furniture are remembered by world_gen.gd (decor), so they are still
# there when the chunk is rebuilt. Items on furniture you built stay on it.

const GD := preload("res://gamedata.gd")
const SPIN := preload("res://spin.gd")
const REACH := 5.0
const SHELF_TIERS := {"shelf": [0.52, 0.02, -0.48, -0.96]}   # item heights inside open shelves

signal message(text)

var cam: Camera3D
var player
var stats
var store            # world_gen.gd, remembers items put on mall furniture
var active = false
var item = ""
var rot_step = 0
var spin = SPIN.new()   # the rotation panel (spin.gd): axis, direction and angles of the item you put down
var ghost: MeshInstance3D
var ghost_mat: StandardMaterial3D
var cur_host = null          # furniture the item would stand on
var cur_parent = null        # node it will be added to (host, or a fridge's Contents)
var cur_local = Vector3.ZERO # position relative to cur_parent
var cur_valid = false
var cur_why = ""

func _ready() -> void:
    ghost = MeshInstance3D.new()
    ghost_mat = StandardMaterial3D.new()
    ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    ghost.material_override = ghost_mat
    ghost.visible = false
    add_child(ghost)

func start(food: String) -> void:
    if not GD.FOOD.has(food) or int(stats.bag.get(food, 0)) <= 0:
        return
    item = food
    active = true
    rot_step = 0
    spin.reset()
    ghost.mesh = GD._merge_parts("food_" + food, GD.FOOD[food]["parts"])

func stop() -> void:
    active = false
    ghost.visible = false

func status() -> String:
    if not active:
        return ""
    var left = int(stats.bag.get(item, 0))
    if cur_valid:
        return "%s (x%d in bag): aim at the floor or any flat surface, then Put here" % [item, left]
    return "%s: %s" % [item, cur_why]

func rotate_item() -> void:
    rot_step = (rot_step + 1) % 4

# Reset: back to the starting angle (no spin, no quarter turns).
func reset_spin() -> void:
    spin.reset()
    rot_step = 0

# Where the item goes, relative to what it stands on: turned by the quarter turns and the rotation panel,
# resting on the surface (see spin.gd xform).
func _local_xform() -> Transform3D:
    return spin.xform(ghost.mesh.get_aabb(), rot_step * PI / 2.0, cur_local)

# Ray from the camera that sees through food items (so you can put things next to other things).
func _ray() -> Dictionary:
    var from = cam.global_position
    var to = from - cam.global_transform.basis.z * REACH
    var ex = [player.get_rid()]
    var space = get_world_3d().direct_space_state
    for i in 8:
        var q = PhysicsRayQueryParameters3D.create(from, to)
        q.exclude = ex
        var r = space.intersect_ray(q)
        if r.is_empty():
            return r
        var c = r.get("collider")
        if c != null and c.has_meta("item"):
            ex.append(c.get_rid())
            continue
        return r
    return {}

func _physics_process(_d: float) -> void:
    if not active or cam == null:
        ghost.visible = false
        return
    if int(stats.bag.get(item, 0)) <= 0:
        stop()
        return
    _aim()
    ghost.visible = cur_host != null
    if cur_host != null:
        ghost.global_transform = cur_parent.global_transform.orthonormalized() * _local_xform()
    ghost_mat.albedo_color = Color(0.2, 1, 0.3, 0.55) if cur_valid else Color(1, 0.2, 0.2, 0.55)

func _aim() -> void:
    cur_host = null
    cur_parent = null
    cur_valid = false
    cur_why = "aim at the floor or any flat surface"
    var r = _ray()
    if r.is_empty():
        return
    var host = r.get("collider")
    if host == null:
        return
    var pos: Vector3 = r["position"]
    var nrm: Vector3 = r["normal"]
    if not host.has_meta("furn"):
        _aim_surface(host, pos, nrm)
        return
    var ln: Vector3 = host.global_transform.basis.inverse() * nrm
    var piece = str(host.get_meta("furn"))
    var lp: Vector3 = host.to_local(pos)
    var size: Vector3 = GD.SIZE[piece]
    var tiers: Array = []
    var parent = host
    if piece == "fridge":
        if bool(host.get_meta("open", false)) and ln.z > 0.6:
            tiers = GD.FRIDGE_SHELVES
            parent = host.get_node_or_null("Contents")
    elif SHELF_TIERS.has(piece) and ln.z > 0.6:
        tiers = SHELF_TIERS[piece]
    cur_host = host
    if piece == "fridge" and ln.z > 0.6 and not bool(host.get_meta("open", false)):
        cur_parent = host
        cur_local = lp
        cur_why = "open the fridge first (Use)"
        return
    if not tiers.is_empty() and parent != null:
        # Snap to the nearest shelf and to a spot along it.
        var best = float(tiers[0])
        for t in tiers:
            if absf(float(t) - lp.y) < absf(best - lp.y):
                best = float(t)
        var half = size.x * 0.5 - 0.14
        cur_parent = parent
        cur_local = Vector3(clampf(snappedf(lp.x, 0.1), -half, half), best, 0.0)
    elif ln.y > 0.7:
        cur_parent = host
        cur_local = Vector3(lp.x, lp.y, lp.z)
    else:
        cur_host = null
        cur_why = "aim at a flat surface (the top, not the side)"
        return
    if _crowded(cur_parent, cur_local, host):
        cur_why = "something is already there"
        return
    cur_valid = true

# Anything that is not furniture: the floor of the mall, a display platform, a floor or wall piece
# you built... Food stands on any flat top (the surface must face up).
# On the mall floor the item belongs to the chunk (world_gen.gd remembers it); on something you
# built it belongs to that piece (it goes back to your bag when you remove the piece).
func _aim_surface(c: Node, pos: Vector3, nrm: Vector3) -> void:
    if nrm.y <= 0.7:
        cur_why = "aim at the floor or a flat surface (the top, not the side)"
        return
    var parent = null
    if c.has_meta("key"):
        parent = c
    elif store != null:
        parent = store.chunk_root_at(pos)
    if parent == null:
        return
    cur_host = parent
    cur_parent = parent
    cur_local = parent.to_local(pos)
    if _crowded(parent, cur_local, parent):
        cur_why = "something is already there"
        return
    cur_valid = true

func _crowded(parent: Node, lp: Vector3, host: Node) -> bool:
    var nodes: Array = []
    for n in host.get_children():
        nodes.append(n)
    var contents = host.get_node_or_null("Contents")
    if contents != null:
        for n in contents.get_children():
            nodes.append(n)
    for n in nodes:
        if n is Node3D and n.has_meta("item"):
            var d = n.position - lp
            if parent != n.get_parent():
                continue
            if Vector2(d.x, d.z).length() < 0.14 and absf(d.y) < 0.2:
                return true
    return false

func place() -> void:
    if not active or not cur_valid or cur_parent == null:
        message.emit(status() if active else "")
        return
    if int(stats.bag.get(item, 0)) <= 0:
        stop()
        return
    var it = GD.make_food(item)
    cur_parent.add_child(it)
    it.transform = _local_xform()
    var in_contents = cur_parent != cur_host
    if cur_host.has_meta("uid") and store != null:
        var id = store.add_decor(str(cur_host.get_meta("uid")), item, it.position, it.rotation.y, in_contents, it.rotation)
        it.set_meta("decor_id", id)
        it.set_meta("decor_host", str(cur_host.get_meta("uid")))
    # A fridge door that is open shows items; closed fridges hide them (layer 0), so match that.
    if in_contents and not bool(cur_host.get_meta("open", false)):
        it.collision_layer = 0
    stats.take_item(item)
    message.emit("Put down %s" % item)
    if int(stats.bag.get(item, 0)) <= 0:
        stop()

func _unhandled_key_input(e: InputEvent) -> void:
    if not active:
        return
    if e is InputEventKey and e.pressed and not e.echo:
        match e.keycode:
            KEY_F: place()
            KEY_R: rotate_item()
