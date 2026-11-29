extends RefCounted
# Seeds, pots and growing fruit.
#   - Eating a fruit has a chance to drop seeds (see FRUITS, "seed").
#   - Aim at an empty pot / planter / small planter and press Use: it plants the seed
#     selected in the Bag (or the first seed you carry).
#   - Plants grow Seedling > Sapling > Fruiting. Use on a fruiting plant harvests it; it
#     drops back to a sapling and grows fruit again, and a harvest may also give a seed.
#   - Use on a growing plant with a Water bottle in the bag waters it: it grows twice as
#     fast for WET_TIME seconds.
# Growth runs on world_time (real seconds, 7x faster while you sleep) and is worked out
# lazily from time stamps, so plants keep growing while their chunk is unloaded.

const GD := preload("res://gamedata.gd")

const SEEDLING_TIME := 90.0   # seconds of growth until a sapling (x the fruit's "slow")
const MATURE_TIME := 270.0    # seconds of growth until it carries fruit (x "slow")
const WET_TIME := 240.0       # how long a Water bottle keeps a plant growing double speed
const HARVEST_SEED_CHANCE := 0.4
const STAGE_NAMES := ["Seedling", "Sapling", "Fruiting"]

const LEAF := Color(0.2, 0.55, 0.25)
const LEAF_L := Color(0.35, 0.7, 0.3)
const STEM := Color(0.35, 0.3, 0.15)

# seed  = chance that eating one drops a seed (a quarter of that again for a second seed)
# slow  = growth time multiplier        yield = fruit per harvest
# tall  = plant height (bushes are lower)   color = colour of the fruit on the plant
const FRUITS := {
    "Apple": {"seed": 0.65, "slow": 1.3, "yield": 3, "tall": 1.0, "color": Color(0.8, 0.12, 0.1)},
    "Banana": {"seed": 0.3, "slow": 1.2, "yield": 3, "tall": 1.0, "color": Color(0.97, 0.85, 0.25)},
    "Orange": {"seed": 0.6, "slow": 1.2, "yield": 3, "tall": 1.0, "color": Color(0.98, 0.58, 0.1)},
    "Pear": {"seed": 0.55, "slow": 1.3, "yield": 3, "tall": 1.0, "color": Color(0.72, 0.8, 0.25)},
    "Peach": {"seed": 0.5, "slow": 1.2, "yield": 3, "tall": 1.0, "color": Color(0.98, 0.7, 0.5)},
    "Lemon": {"seed": 0.5, "slow": 1.1, "yield": 3, "tall": 0.9, "color": Color(0.98, 0.9, 0.2)},
    "Grapes": {"seed": 0.45, "slow": 0.9, "yield": 4, "tall": 0.7, "color": Color(0.45, 0.2, 0.6)},
    "Strawberry": {"seed": 0.55, "slow": 0.7, "yield": 4, "tall": 0.5, "color": Color(0.9, 0.15, 0.2)},
}

static var world_time := 0.0

static func is_fruit(item: String) -> bool:
    return FRUITS.has(item)

static func fruit_names() -> Array:
    return FRUITS.keys()

# Seeds dropped by eating one fruit: 0, 1 or (rarely) 2.
static func roll_seeds(fruit: String) -> int:
    if not FRUITS.has(fruit):
        return 0
    var ch = float(FRUITS[fruit]["seed"])
    if randf() >= ch:
        return 0
    return 2 if randf() < ch * 0.25 else 1

# ---------- plant state (stored in the pot's meta "plants": one Dictionary per slot) ----------
# A planted slot is {fruit, progress (seconds of growth), stamp (world_time of the last
# update), wet (world_time until which it is watered)}. An empty slot is {}.

static func slot_count(body: Node) -> int:
    return int(body.get_meta("slots", 0))

static func plants_of(body: Node) -> Array:
    var arr: Array = body.get_meta("plants", [])
    var n = slot_count(body)
    while arr.size() < n:
        arr.append({})
    body.set_meta("plants", arr)
    return arr

static func times(fruit: String) -> Vector2:
    var s = float(FRUITS[fruit]["slow"])
    return Vector2(SEEDLING_TIME * s, MATURE_TIME * s)

static func stage_of(p: Dictionary) -> int:
    if p.is_empty():
        return -1
    var t = times(str(p["fruit"]))
    var g = float(p["progress"])
    if g >= t.y:
        return 2
    if g >= t.x:
        return 1
    return 0

static func is_wet(p: Dictionary) -> bool:
    return not p.is_empty() and float(p["wet"]) > world_time

# Bring one plant up to date: growth since its last stamp, double while it was watered.
static func advance(p: Dictionary) -> void:
    if p.is_empty():
        return
    var now = world_time
    var last = float(p["stamp"])
    var dt = maxf(0.0, now - last)
    var wet = clampf(minf(now, float(p["wet"])) - last, 0.0, dt)
    var t = times(str(p["fruit"]))
    p["progress"] = minf(float(p["progress"]) + dt + wet, t.y)
    p["stamp"] = now

static func percent(p: Dictionary) -> int:
    var t = times(str(p["fruit"]))
    return int(clampf(float(p["progress"]) / t.y, 0.0, 1.0) * 100.0)

static func new_plant(fruit: String, progress: float = 0.0) -> Dictionary:
    return {"fruit": fruit, "progress": progress, "stamp": world_time, "wet": 0.0}

# Used when the mall generates a pot: some come already growing (random stage).
static func random_state(rng: RandomNumberGenerator, slots: int, chance: float) -> Array:
    var out: Array = []
    var names = fruit_names()
    for i in slots:
        var roll = rng.randf()
        var pick = rng.randi()
        var frac = rng.randf()
        if roll < chance:
            var f = str(names[pick % names.size()])
            out.append(new_plant(f, frac * times(f).y * 1.05))
        else:
            out.append({})
    return out

static func load_state(body: Node, arr: Array) -> void:
    body.set_meta("plants", arr.duplicate(true))
    refresh(body)

static func state_of(body: Node) -> Array:
    var arr: Array = body.get_meta("plants", [])
    return arr.duplicate(true)

# ---------- looks ----------
static func _parts(fruit: String, st: int) -> Array:
    var def: Dictionary = FRUITS[fruit]
    var tall = float(def["tall"])
    var fc: Color = def["color"]
    if st == 0:
        return [
            [Vector3(0.015, 0.07, 0.015), Vector3(0, 0.035, 0), STEM],
            [Vector3(0.07, 0.012, 0.035), Vector3(-0.035, 0.075, 0), LEAF_L],
            [Vector3(0.07, 0.012, 0.035), Vector3(0.035, 0.085, 0), LEAF_L],
        ]
    if st == 1:
        var h = 0.22 * tall
        return [
            [Vector3(0.03, h, 0.03), Vector3(0, h * 0.5, 0), STEM],
            [Vector3(0.18, 0.1, 0.18), Vector3(0, h + 0.03, 0), LEAF],
            [Vector3(0.1, 0.08, 0.1), Vector3(0.08, h * 0.6, 0.03), LEAF_L],
        ]
    var h2 = 0.32 * tall
    var w = 0.12 + 0.16 * tall
    var parts: Array = [
        [Vector3(0.04, h2, 0.04), Vector3(0, h2 * 0.5, 0), STEM],
        [Vector3(w, 0.16, w), Vector3(0, h2 + 0.04, 0), LEAF],
        [Vector3(w * 0.6, 0.12, w * 0.6), Vector3(w * 0.25, h2 * 0.65, 0.04), LEAF_L],
    ]
    var fs = 0.06 + 0.02 * tall
    var spots = [Vector3(-0.45, 0.62, 0.5), Vector3(0.5, 0.5, -0.3), Vector3(0.05, 0.95, 0.55), Vector3(0.45, 0.82, 0.45)]
    for s in spots:
        var sp: Vector3 = s
        parts.append([Vector3(fs, fs, fs), Vector3(sp.x * w * 0.55, h2 + (sp.y - 0.5) * 0.2, sp.z * w * 0.55), fc])
    return parts

# Redraw every slot of a pot (and bring its plants up to date first).
static func refresh(body: Node) -> void:
    var arr = plants_of(body)
    var holder: Node3D = body.get_node_or_null("Plants")
    if holder == null:
        holder = Node3D.new()
        holder.name = "Plants"
        body.add_child(holder)
    var slots: Array = GD.PLANT_SLOTS[str(body.get_meta("furn"))]
    for i in arr.size():
        var p: Dictionary = arr[i]
        advance(p)
        var nm = "P%d" % i
        var mi: MeshInstance3D = holder.get_node_or_null(nm)
        var st = stage_of(p)
        if st < 0:
            if mi != null:
                mi.visible = false
            continue
        if mi == null:
            mi = MeshInstance3D.new()
            mi.name = nm
            mi.material_override = GD._vertex_mat()
            mi.position = slots[i]
            holder.add_child(mi)
        var key = "plant_%s_%d" % [str(p["fruit"]), st]
        if str(mi.get_meta("shown", "")) != key:
            mi.mesh = GD._merge_parts(key, _parts(str(p["fruit"]), st))
            mi.set_meta("shown", key)
        mi.visible = true

# ---------- using a pot ----------
# What the crosshair prompt shows next to the pot's name.
static func hint(body: Node, stats) -> String:
    var arr = plants_of(body)
    var ripe = false
    var empty = false
    var dry = false
    var info = ""
    for p in arr:
        advance(p)
        var st = stage_of(p)
        if st < 0:
            empty = true
        elif st == 2:
            ripe = true
        else:
            if not is_wet(p):
                dry = true
        if st >= 0 and info == "":
            info = "%s %s %d%%" % [str(p["fruit"]), STAGE_NAMES[st].to_lower(), percent(p)]
            if is_wet(p):
                info += ", watered"
    if ripe:
        return "Use (harvest)"
    var has_seed: bool = str(stats.pick_seed()) != ""
    if empty and has_seed:
        return "Use (plant %s seed)" % str(stats.pick_seed())
    if dry and int(stats.bag.get("Water bottle", 0)) > 0:
        return "Use (water) - " + info
    if info != "":
        return info
    return "Empty. Eat fruit to find seeds"

# Use on a pot. Returns the toast text.
static func use(body: Node, stats) -> String:
    var arr = plants_of(body)
    for p in arr:
        advance(p)
    # 1. harvest anything that is fruiting
    var fruit_n = {}
    var seeds_n = 0
    for p in arr:
        if stage_of(p) != 2:
            continue
        var f = str(p["fruit"])
        var n = int(FRUITS[f]["yield"])
        stats.add_item(f, n)
        fruit_n[f] = int(fruit_n.get(f, 0)) + n
        if randf() < HARVEST_SEED_CHANCE:
            stats.add_seed(f, 1)
            seeds_n += 1
        p["progress"] = times(f).x
        p["stamp"] = world_time
    if not fruit_n.is_empty():
        refresh(body)
        var bits = PackedStringArray()
        for f2 in fruit_n:
            bits.append("%d %s" % [fruit_n[f2], f2])
        var msg = "Harvested " + ", ".join(bits)
        if seeds_n > 0:
            msg += " (+%d seed%s)" % [seeds_n, "" if seeds_n == 1 else "s"]
        return msg
    # 2. plant a seed in an empty slot
    var fruit_seed: String = stats.pick_seed()
    for i in arr.size():
        var q: Dictionary = arr[i]
        if q.is_empty() and fruit_seed != "":
            stats.take_seed(fruit_seed)
            arr[i] = new_plant(fruit_seed)
            body.set_meta("plants", arr)
            refresh(body)
            return "Planted %s seed" % fruit_seed
    # 3. water what is growing
    var dry = false
    var any = false
    for p in arr:
        if stage_of(p) >= 0:
            any = true
            if not is_wet(p):
                dry = true
    if dry:
        if int(stats.bag.get("Water bottle", 0)) > 0:
            stats.take_item("Water bottle")
            for p in arr:
                if stage_of(p) >= 0:
                    p["wet"] = world_time + WET_TIME
            return "Watered. It grows twice as fast for a while"
        return "Dry. Use a Water bottle on it to double growth"
    if any:
        return hint(body, stats) + " (already watered)"
    return "Empty. Eat fruit to find seeds, then plant one here"

# Called before a pot is picked up, dismantled or removed: plants come out as seeds
# (and fruit, if they were ripe). Returns a short text, or "" if nothing was planted.
static func uproot(body: Node, stats) -> String:
    if not body.has_meta("plants"):
        return ""
    var arr: Array = body.get_meta("plants")
    var seeds_n = 0
    var fruit_n = 0
    for p in arr:
        if p.is_empty():
            continue
        advance(p)
        var f = str(p["fruit"])
        stats.add_seed(f, 1)
        seeds_n += 1
        if stage_of(p) == 2:
            var n = int(FRUITS[f]["yield"])
            stats.add_item(f, n)
            fruit_n += n
    body.set_meta("plants", [])
    if seeds_n == 0:
        return ""
    var txt = "uprooted: +%d seed%s" % [seeds_n, "" if seeds_n == 1 else "s"]
    if fruit_n > 0:
        txt += ", +%d fruit" % fruit_n
    return txt
