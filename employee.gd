extends CharacterBody3D
# A store employee. Wanders about harmlessly. hunt.gd sets `hunting` (it is night or hunt day) and
# `swarm` (it is the night of the hunt day). From those this script works out `chasing`:
#   - swarm: always chasing, straight at you wherever you are.
#   - normal night: chasing only after it SEES you (clear line, within SIGHT_RANGE). It runs to where it
#     last saw you and gives up LOSE_TIME seconds after losing sight of you, then goes back to wandering.
# While chasing it hurts the player on contact.
# Employees can't be killed and can't damage furniture; you survive them by building.
#
# Collision: layer 4 (own layer, so the player and the build ray never bump into it),
# mask 1 = floors, walls and every piece of furniture, whether the mall generated it or
# you placed / built it. Flat rugs live on layer 2, so employees walk over rugs like you do.
# Because the body is a normal CharacterBody3D, it can never pass through any of that.
# The steering below only keeps it from getting stuck.
#
# Phone-friendly: all employees share one set of meshes and materials (5 small parts each),
# and obstacle checks run 10 times a second instead of every frame.

const GD := preload("res://gamedata.gd")
const SAVE := preload("res://save_manager.gd")
const FAR_DIST := 30.0         # Low graphics: an employee further than this from you checks for obstacles less often
const FAR_STEER_EVERY := 0.3
const WALK := 4.6              # slower than your sprint (6.5), faster than your walk (4.0)
const WANDER := 1.4           # slow stroll when not chasing
const TURN := 8.0
const HIT_RANGE := 1.3
const HIT_DAMAGE := 18.0
const HIT_COOLDOWN := 1.0
const PROBE := 0.9             # how far ahead to look for something in the way (metres)
const STEER_EVERY := 0.1       # seconds between obstacle checks
const SIGHT_RANGE := 22.0      # normal night: how far an employee can see you (metres)
const LOSE_TIME := 4.0         # normal night: seconds it keeps chasing (to where it last saw you) after losing sight
const LOOK_EVERY := 0.2        # seconds between sight checks

static var shared := {}        # meshes and materials, built once for every employee

var target: Node3D
var hunting = false           # set by hunt.gd: it is night
var swarm = false             # set by hunt.gd: it is the hunt night, everybody comes for you
var chasing = false           # worked out below from hunting / swarm / sight
var lose_t = 0.0              # normal night: time left before it gives up
var look_t = 0.0
var last_seen = Vector3.ZERO  # normal night: where it last saw you
var wander_dir = Vector3.ZERO
var wander_t = 0.0
var stats
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var dir = Vector3.ZERO
var side = 1.0                # which way we go round an obstacle (1 left, -1 right)
var hold_dir = Vector3.ZERO
var hold_t = 0.0
var steer_t = 0.0
var hit_t = 0.0
var check_t = 0.0
var last_pos = Vector3.ZERO

func _ready() -> void:
    collision_layer = 4
    collision_mask = 1
    floor_snap_length = 0.3
    floor_max_angle = deg_to_rad(50.0)
    side = 1.0 if randf() < 0.5 else -1.0
    steer_t = randf() * STEER_EVERY      # spread the checks so they don't all land on one frame
    look_t = randf() * LOOK_EVERY
    add_to_group("employees")
    var cs = CollisionShape3D.new()
    var cap = CapsuleShape3D.new()
    cap.radius = 0.35
    cap.height = 1.8
    cs.shape = cap
    cs.position.y = 0.9
    add_child(cs)
    _look()
    last_pos = global_position

static func _shared(key: String, make: Callable):
    if not shared.has(key):
        shared[key] = make.call()
    return shared[key]

static func _box(size: Vector3) -> BoxMesh:
    var b = BoxMesh.new()
    b.size = size
    return b

static func _mat(color: Color, glow: bool) -> StandardMaterial3D:
    var m = StandardMaterial3D.new()
    m.albedo_color = color
    if glow:
        m.emission_enabled = true
        m.emission = color
        m.emission_energy_multiplier = 2.0
    return m

func _part(key: String, size: Vector3, pos: Vector3, color: Color, glow: bool = false) -> void:
    var mi = MeshInstance3D.new()
    mi.mesh = _shared("mesh_" + key, func(): return _box(size))
    mi.material_override = _shared("mat_" + key, func(): return _mat(color, glow))
    mi.position = pos
    add_child(mi)

# Blocky store worker: dark trousers, blue shirt, pale head, red eyes, arms out in front.
func _look() -> void:
    _part("legs", Vector3(0.5, 0.8, 0.3), Vector3(0, 0.4, 0), Color(0.15, 0.15, 0.18))
    _part("torso", Vector3(0.6, 0.7, 0.35), Vector3(0, 1.15, 0), Color(0.12, 0.25, 0.7))
    _part("head", Vector3(0.34, 0.36, 0.34), Vector3(0, 1.72, 0), Color(0.85, 0.75, 0.65))
    _part("eyes", Vector3(0.22, 0.05, 0.02), Vector3(0, 1.76, -0.175), Color(1, 0.1, 0.05), true)
    _part("arms", Vector3(0.9, 0.14, 0.65), Vector3(0, 1.3, -0.3), Color(0.12, 0.25, 0.7))

# True if walking `d` for PROBE metres would hit something (furniture, wall...).
# Tested from slightly above the floor so the floor itself never counts.
func _blocked(d: Vector3) -> bool:
    var from = Transform3D(global_transform.basis, global_position + Vector3(0, 0.15, 0))
    var hit = KinematicCollision3D.new()
    if not test_move(from, d * PROBE, hit):
        return false
    # Stairs are a ramp: walking into one is not "blocked", employees climb them (they can't go through the side).
    var c = hit.get_collider()
    if c != null and c.has_meta("piece") and GD.RAMPS.has(str(c.get_meta("piece"))) and hit.get_normal().y > 0.6:
        return false
    return true

# Pick a walking direction: straight at the player if the way is clear, otherwise swing
# round whatever is in the way. Keeps going round the same side to avoid dithering.
func _steer(want: Vector3, delta: float) -> Vector3:
    if want == Vector3.ZERO:
        return want
    hold_t -= delta
    if hold_t > 0.0 and not _blocked(hold_dir):
        return hold_dir
    if not _blocked(want):
        return want
    for a in [0.6, 1.2, 1.9, 2.6]:
        for s in [side, -side]:
            var d = want.rotated(Vector3.UP, a * s)
            if not _blocked(d):
                side = s
                hold_dir = d
                hold_t = 0.5
                return d
    return want.rotated(Vector3.UP, 1.6 * side)

# A closed door that is not locked right in front of us: open it. A locked one stays shut.
func _try_door(d: Vector3) -> void:
    var q = PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.0, 0), global_position + Vector3(0, 1.0, 0) + d * 1.5)
    q.collision_mask = 1
    q.exclude = [get_rid()]
    var hit = get_world_3d().direct_space_state.intersect_ray(q)
    if hit.is_empty():
        return
    var c = hit.get("collider")
    if c != null and c.has_meta("lockable") and not bool(c.get_meta("open", false)) and not bool(c.get_meta("locked", false)):
        GD.set_door_open(c, true, true, global_position)

# A hit only lands if nothing solid (wall, half wall, window, closed door, furniture) is between the
# employee's chest and you. Two lines are checked, to your eyes and to your hips (lower when lying down).
func _can_reach() -> bool:
    var space = get_world_3d().direct_space_state
    var from = global_position + Vector3(0, 1.2, 0)
    var spots = [target.global_position + Vector3(0, 0.9, 0)]
    if target.get("cam") != null:
        spots.append(target.cam.global_position)
    for p in spots:
        var q = PhysicsRayQueryParameters3D.create(from, p)
        q.collision_mask = 1
        q.exclude = [get_rid(), target.get_rid()]
        if space.intersect_ray(q).is_empty():
            return true
    return false

# Can this employee see the player right now? Clear line from its eyes to the player's body or eyes,
# within SIGHT_RANGE. Walls, closed doors, furniture and glass block the view.
func _sees_target() -> bool:
    var space = get_world_3d().direct_space_state
    var from = global_position + Vector3(0, 1.6, 0)
    var spots = [target.global_position + Vector3(0, 0.9, 0)]
    if target.get("cam") != null:
        spots.append(target.cam.global_position)
    for p in spots:
        if from.distance_to(p) > SIGHT_RANGE:
            continue
        var q = PhysicsRayQueryParameters3D.create(from, p)
        q.collision_mask = 1
        q.exclude = [get_rid(), target.get_rid()]
        if space.intersect_ray(q).is_empty():
            return true
    return false

func _physics_process(delta: float) -> void:
    if target == null or not is_instance_valid(target):
        return
    hit_t = maxf(0.0, hit_t - delta)
    var to = target.global_position - global_position
    var rise = absf(to.y)
    to.y = 0.0
    var dist = to.length()      # real distance to the player (used for the hit)
    # Work out whether we are chasing.
    if not hunting:
        chasing = false
        lose_t = 0.0
    elif swarm:
        chasing = true
    else:
        look_t -= delta
        if look_t <= 0.0:
            look_t = LOOK_EVERY
            if _sees_target():
                lose_t = LOSE_TIME
                last_seen = target.global_position
        lose_t = maxf(0.0, lose_t - delta)
        chasing = lose_t > 0.0
    # Where we are heading: the player in a swarm, otherwise the spot where we last saw the player.
    var goal = to
    if chasing and not swarm:
        goal = last_seen - global_position
        goal.y = 0.0
    var goal_dist = goal.length()
    var want = goal.normalized() if goal_dist > 0.01 else Vector3.ZERO
    if not chasing:
        # Off duty: stroll in a random direction for a few seconds, sometimes stand still.
        wander_t -= delta
        if wander_t <= 0.0:
            wander_t = randf_range(2.0, 5.0)
            wander_dir = Vector3.ZERO if randf() < 0.3 else Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
        want = wander_dir

    var gap = STEER_EVERY
    if SAVE.low_graphics and dist > FAR_DIST:
        gap = FAR_STEER_EVERY
    steer_t -= delta
    if steer_t <= 0.0:
        steer_t = gap
        dir = _steer(want, gap)
        if chasing and want != Vector3.ZERO:
            _try_door(want)

    # Stuck detector: wanted to travel ~2.7 m in 0.6 s but barely moved -> go round the other way.
    check_t += delta
    if check_t >= 0.6:
        var moved = global_position.distance_to(last_pos)
        last_pos = global_position
        check_t = 0.0
        if not chasing and want != Vector3.ZERO and moved < 0.3:
            wander_t = 0.0    # walked into something: pick another direction
        elif chasing and goal_dist > 2.0 and moved < 0.5:
            side = -side
            hold_dir = want.rotated(Vector3.UP, 1.7 * side)
            hold_t = 1.0
            steer_t = 0.0

    var spd = 0.0
    if chasing:
        spd = WALK if goal_dist > 0.9 else 0.0
    elif want != Vector3.ZERO:
        spd = WANDER
    velocity.x = dir.x * spd
    velocity.z = dir.z * spd
    if not is_on_floor():
        velocity.y -= gravity * delta
    else:
        velocity.y = 0.0
    move_and_slide()

    var face = dir if dir != Vector3.ZERO else want
    if face != Vector3.ZERO:
        rotation.y = lerp_angle(rotation.y, atan2(-face.x, -face.z), minf(1.0, TURN * delta))

    if chasing and dist < HIT_RANGE and rise < 1.6 and hit_t <= 0.0 and stats != null and _can_reach():
        hit_t = HIT_COOLDOWN
        stats.health -= HIT_DAMAGE
        stats.sleeping = false
        if target.has_method("stand_up"):
            target.stand_up()   # a hit knocks you out of the chair / bed
        stats.notice.emit("%s, an employee got you!" % stats.player_name)
        get_tree().call_group("sfx", "play", "hit", 1.0, 0.0)
