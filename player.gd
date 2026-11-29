extends CharacterBody3D
# First-person controller. Touch: left half = move stick, right half = look.
# Desktop: WASD + mouse, Shift sprint, Space jump, Esc frees the mouse.

const SPEED := 4.0
const SPRINT := 6.5
const JUMP := 4.5
const LOOK_SENS := 0.005

var cam: Camera3D
var move_touch = -1
var look_touch = -1
var move_origin = Vector2.ZERO
var move_vec = Vector2.ZERO
var want_jump = false
var run_moved = false
var running = false   # Run button: stays on while you keep moving, switches off when you stop
const STEP_FILES := ["footstep_1", "footstep_2", "footstep_3", "footstep_4"]   # sounds/ (one step each)
const STEP_DB := 0.0
const STRIDE := 1.9          # metres walked per step: running covers ground faster, so steps come faster
var step_players: Array = []
var step_streams: Array = []
var step_dist := STRIDE
var step_next := 0
var step_last := -1
var body_col: CollisionShape3D
var pose = ""                 # "" standing, "sit" on a chair, "lie" on a bed
var pose_yaw = 0.0            # the way the seat / bed faces: you can only look this far round from it
var pose_range = 2.0
var pose_return = Vector3.ZERO   # where you stood before, you go back there when you get up
var busy = false              # getting up: no walking until the move is done
var _pose_tw: Tween
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
    floor_max_angle = deg_to_rad(50.0)
    var cs = CollisionShape3D.new()
    var cap = CapsuleShape3D.new()
    cap.radius = 0.35
    cap.height = 1.8
    cs.shape = cap
    cs.position.y = 0.9
    add_child(cs)
    body_col = cs
    cam = Camera3D.new()
    cam.position.y = 1.6
    add_child(cam)
    cam.current = true
    for n in STEP_FILES:
        for e in ["ogg", "wav", "mp3"]:
            var path = "res://sounds/%s.%s" % [n, e]
            if ResourceLoader.exists(path):
                step_streams.append(load(path))
                break
    if step_streams.size() > 0:
        for i in 2:   # two players take turns so one step's tail is not cut by the next
            var sp = AudioStreamPlayer.new()
            sp.volume_db = STEP_DB
            add_child(sp)
            step_players.append(sp)
    if not OS.has_feature("mobile"):
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(e: InputEvent) -> void:
    if e is InputEventScreenTouch:
        var t = e as InputEventScreenTouch
        var half = get_viewport().get_visible_rect().size.x * 0.5
        if t.pressed:
            if t.position.x < half and move_touch == -1:
                move_touch = t.index
                move_origin = t.position
            elif t.position.x >= half and look_touch == -1:
                look_touch = t.index
        else:
            if t.index == move_touch:
                move_touch = -1
                move_vec = Vector2.ZERO
            elif t.index == look_touch:
                look_touch = -1
    elif e is InputEventScreenDrag:
        var d = e as InputEventScreenDrag
        if d.index == move_touch:
            move_vec = ((d.position - move_origin) / 120.0).limit_length(1.0)
        elif d.index == look_touch:
            _look(d.relative)
    elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _look((e as InputEventMouseMotion).relative)
    elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
        if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        else:
            Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

# Called by the on-screen Jump button; the jump happens on the next physics frame if you are on the ground.
func jump() -> void:
    want_jump = true

# Called by the on-screen Run button. Works while you are already walking.
func toggle_run() -> void:
    running = not running
    run_moved = false   # tapped while standing still: it waits until you start moving

# Sit down or lie down: fly to `pos` (feet on the floor under the seat), turn to `yaw`, drop the camera
# to `eye` metres and tilt it to `pitch`. The body collision is switched off while posed so you can't be
# pushed out of the furniture. Walking input (or Stand up) gets you up again.
func start_pose(kind: String, pos: Vector3, yaw: float, eye: float, pitch: float, yaw_range: float) -> void:
    if pose == "" and not busy:
        pose_return = global_position
    if _pose_tw != null:
        _pose_tw.kill()
    pose = kind
    busy = false
    pose_yaw = yaw
    pose_range = yaw_range
    velocity = Vector3.ZERO
    running = false
    body_col.set_deferred("disabled", true)
    var ty: float = rotation.y + wrapf(yaw - rotation.y, -PI, PI)
    _pose_tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    _pose_tw.tween_property(self, "global_position", pos, 0.4)
    _pose_tw.tween_property(self, "rotation:y", ty, 0.4)
    _pose_tw.tween_property(cam, "position:y", eye, 0.4)
    _pose_tw.tween_property(cam, "rotation:x", pitch, 0.4)

# Get up. restore = false just drops the pose where you are (death: you are moved away anyway).
func stand_up(restore: bool = true) -> void:
    if pose == "":
        return
    pose = ""
    if _pose_tw != null:
        _pose_tw.kill()
    if restore:
        busy = true
        _pose_tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
        _pose_tw.tween_property(self, "global_position", pose_return + Vector3(0, 0.03, 0), 0.3)
        _pose_tw.tween_property(cam, "position:y", 1.6, 0.3)
        _pose_tw.tween_property(cam, "rotation:x", 0.0, 0.3)
        _pose_tw.chain().tween_callback(_end_stand)
    else:
        cam.position.y = 1.6
        cam.rotation.x = 0.0
        _end_stand()

func _end_stand() -> void:
    busy = false
    velocity = Vector3.ZERO
    body_col.set_deferred("disabled", false)

func _look(rel: Vector2) -> void:
    if pose != "":
        var d: float = wrapf(rotation.y - rel.x * LOOK_SENS - pose_yaw, -PI, PI)
        rotation.y = pose_yaw + clampf(d, -pose_range, pose_range)
    else:
        rotate_y(-rel.x * LOOK_SENS)
    cam.rotation.x = clampf(cam.rotation.x - rel.y * LOOK_SENS, -1.4, 1.4)

func _physics_process(delta: float) -> void:
    if pose != "" or busy:
        velocity = Vector3.ZERO
        if pose != "":
            var wasd: bool = Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_D)
            if move_vec.length() > 0.5 or wasd or want_jump:
                stand_up()
        want_jump = false
        return
    var dir = move_vec
    if dir == Vector2.ZERO:
        dir.x = float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
        dir.y = float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
    if dir == Vector2.ZERO:
        if run_moved:
            running = false   # you ran and then stopped: next time you walk, tap Run to run again
            run_moved = false
    elif running:
        run_moved = true
    var spd = SPRINT if (running or Input.is_physical_key_pressed(KEY_SHIFT)) else SPEED
    var wish = global_transform.basis * Vector3(dir.x, 0.0, dir.y) * spd
    velocity.x = wish.x
    velocity.z = wish.z
    if not is_on_floor():
        velocity.y -= gravity * delta
    elif want_jump or Input.is_physical_key_pressed(KEY_SPACE):
        velocity.y = JUMP
    else:
        velocity.y = 0.0
    want_jump = false
    move_and_slide()
    # Footsteps: one step every STRIDE metres walked on the ground (so running = faster steps).
    if step_players.size() > 0:
        var horiz = Vector2(velocity.x, velocity.z).length()
        if is_on_floor() and horiz > 0.5:
            step_dist += horiz * delta
            if step_dist >= STRIDE:
                step_dist = 0.0
                _step()
        else:
            step_dist = STRIDE   # the first step comes right away when you start moving again

func _step() -> void:
    var k = randi() % step_streams.size()
    if k == step_last and step_streams.size() > 1:
        k = (k + 1) % step_streams.size()
    step_last = k
    var sp: AudioStreamPlayer = step_players[step_next]
    step_next = (step_next + 1) % step_players.size()
    sp.stream = step_streams[k]
    sp.pitch_scale = randf_range(0.94, 1.06)
    sp.play()
