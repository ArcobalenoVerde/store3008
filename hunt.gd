extends Node3D
# Employees live on the map all the time. They are placed once around the whole (fixed size) map
# and then stay put: they never pop up next to you. They only CHASE and hit you at night and on
# hunt days (day 5 of every 7-day week, see day_night.gd); the rest of the time they wander.
#
# The mall around you is loaded in chunks. An employee whose chunk is not loaded is "parked"
# (hidden, frozen). While a hunt is on, parked employees keep walking towards you out of sight,
# so they arrive at the edge of the loaded area in the fog, like the furniture does.
# Tune everything with the variables below.

const EMPLOYEE := preload("res://employee.gd")

signal hunt_started
signal hunt_ended

@export var start_count := 10            # employees on the first hunt day
@export var chunks_per_employee := 168.0 # map density: 1 employee per this many chunks (the old 10 on 41x41 chunks)
@export var phone_cap := 30              # hard ceiling for phones: during a hunt they all converge on you
@export var weeks_to_max := 6            # the count climbs from start_count to the max over this many weeks
@export var spawn_far := 45.0            # employees are placed at least this far from you (metres)
@export var hunt_on_hunt_day := true     # chase you all day on the hunt day
@export var hunt_at_night := true        # chase you every night
@export var parked_speed := 14.0         # how fast parked (unloaded, unseen) employees close in during a hunt: the map is big

var clock
var player
var stats
var store            # world_gen.gd: gives the map size and which chunks are loaded
var active = false
var started = false
var employees: Array = []

# The maximum is worked out from the map: the same employee density as the original map
# (chunks / chunks_per_employee), never below start_count, never above phone_cap.
# 81x81 chunks -> 39 by density -> capped at 30.
func max_count() -> int:
    var by_density := roundi(float(store.chunk_count()) / chunks_per_employee) if store != null else phone_cap
    return clampi(by_density, start_count, maxi(start_count, phone_cap))

# The weekly increase is worked out so the max is reached in weeks_to_max weeks.
# 10 -> 30 over 6 weeks -> +4 a week.
func per_week() -> int:
    return maxi(1, ceili(float(max_count() - start_count) / float(maxi(1, weeks_to_max - 1))))

# How many employees hunt you in a given week: 10, 14, 18, 22, 26, 30, 30, 30...
func count_for_week(w: int) -> int:
    return mini(max_count(), start_count + (w - 1) * per_week())

func count_now() -> int:
    return count_for_week(clock.week())

func _process(delta: float) -> void:
    if clock == null or player == null or store == null or not started:
        return
    # `active` = they are chasing you right now (night, or hunt day). Otherwise they just wander.
    var want: bool = (clock.is_hunt_day() and hunt_on_hunt_day) or (clock.is_night and hunt_at_night)
    if want != active:
        active = want
        if active:
            hunt_started.emit()
        else:
            hunt_ended.emit()
    employees = employees.filter(func(e): return is_instance_valid(e))
    while employees.size() < count_now():
        _spawn_one()
    for e in employees:
        e.chasing = active
        _update_employee(e, delta)

# Called by main.gd once the player has been put on the map (and after every death):
# remove all employees and place them again around the whole map.
func scatter() -> void:
    for e in employees:
        if is_instance_valid(e):
            e.queue_free()
    employees.clear()
    started = true
    for i in count_now():
        _spawn_one()

# A new employee at a random spot of the map, far from the player. It is parked until its chunk loads.
func _spawn_one() -> void:
    var p = store.random_point(6.0)
    for i in 30:
        p = store.random_point(6.0)
        if Vector2(p.x, p.z).distance_to(Vector2(player.global_position.x, player.global_position.z)) >= spawn_far:
            break
    var e = CharacterBody3D.new()
    e.set_script(EMPLOYEE)
    e.target = player
    e.stats = stats
    add_child(e)
    e.global_position = Vector3(p.x, 0.05, p.z)
    e.set_meta("state", "parked")
    _park(e)
    employees.append(e)

func _park(e) -> void:
    e.set_meta("state", "parked")
    e.visible = false
    e.set_physics_process(false)
    e.velocity = Vector3.ZERO

func _update_employee(e, delta: float) -> void:
    var state = str(e.get_meta("state", "parked"))
    var loaded: bool = store.chunks.has(store._chunk_of(e.global_position))
    if state == "parked":
        if loaded:
            e.set_meta("state", "settling")   # the chunk just loaded: give its furniture a moment to exist
            e.set_meta("settle", 0.2)
            e.global_position.y = 0.05
        elif active:
            _creep(e, delta)
    elif state == "settling":
        var t = float(e.get_meta("settle", 0.0)) - delta
        e.set_meta("settle", t)
        if t <= 0.0:
            _free_up(e)
            e.visible = true
            e.set_physics_process(true)
            e.set_meta("state", "active")
    else:
        if not loaded:
            _park(e)      # you left it behind: its chunk is gone
        elif e.global_position.y < -3.0:
            e.global_position.y = 0.1
            e.velocity = Vector3.ZERO

# Parked employees walk straight at the player (no collision, nobody can see them).
func _creep(e, delta: float) -> void:
    var to: Vector3 = player.global_position - e.global_position
    to.y = 0.0
    if to.length() < 1.0:
        return
    var h = store.half_size() - 2.0
    var p: Vector3 = e.global_position + to.normalized() * parked_speed * delta
    e.global_position = Vector3(clampf(p.x, -h, h), 0.05, clampf(p.z, -h, h))

# If the employee woke up inside furniture, move it to a free patch of floor close by.
func _free_up(e) -> void:
    if _spot_free(e.global_position):
        return
    for i in 24:
        var p: Vector3 = e.global_position + Vector3(randf_range(-8.0, 8.0), 0.0, randf_range(-8.0, 8.0))
        if _spot_free(p):
            e.global_position = Vector3(p.x, 0.05, p.z)
            return

# Is there floor at ground level here with room for a standing employee?
func _spot_free(p: Vector3) -> bool:
    if not store.chunks.has(store._chunk_of(p)):
        return false
    var space = get_world_3d().direct_space_state
    var rq = PhysicsRayQueryParameters3D.create(Vector3(p.x, 3.0, p.z), Vector3(p.x, -1.0, p.z))
    rq.collision_mask = 1
    var hit = space.intersect_ray(rq)
    if hit.is_empty() or absf(hit.position.y) > 0.3:
        return false    # no floor, or the top of a table or shelf
    var shape = CapsuleShape3D.new()
    shape.radius = 0.4
    shape.height = 1.8
    var sq = PhysicsShapeQueryParameters3D.new()
    sq.shape = shape
    sq.collision_mask = 1
    sq.transform = Transform3D(Basis(), Vector3(p.x, 1.0, p.z))
    return space.intersect_shape(sq, 1).is_empty()
