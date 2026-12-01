extends RefCounted
# Rotation of the piece / item you are about to place (the on-screen rotation panel in main.gd).
# The arrow button spins it STEP degrees around the chosen axis (X, Y or Z) in the chosen direction.
# Tapping the axis that is already selected flips the direction (+ / -). Reset puts every angle back to 0.
# Shared by build_system.gd (furniture from the build bar / bag) and decor.gd (items you put down).

const STEP := 15.0

var axis := 1                    # 0 = X, 1 = Y, 2 = Z
var dir := 1.0                   # +1 or -1
var angles := Vector3.ZERO       # degrees around X, Y and Z

func spin() -> void:
    angles[axis] = wrapf(angles[axis] + dir * STEP, -180.0, 180.0)

# A different axis starts in the + direction; the same axis again flips the direction.
func set_axis(a: int) -> void:
    if a == axis:
        dir = -dir
    else:
        axis = a
        dir = 1.0

func next_axis() -> void:
    set_axis((axis + 1) % 3)

func reset() -> void:
    angles = Vector3.ZERO

func is_default() -> bool:
    return angles == Vector3.ZERO

func text() -> String:
    return "X %d°   Y %d°   Z %d°" % [roundi(angles.x), roundi(angles.y), roundi(angles.z)]

func basis() -> Basis:
    return Basis.from_euler(Vector3(deg_to_rad(angles.x), deg_to_rad(angles.y), deg_to_rad(angles.z)))

# The transform of a model that is turned `yaw` radians (the old quarter turns) and then spun by these angles.
# `box` is the model's local bounding box, `at` is where its origin goes when it is NOT spun.
# The model turns around the middle of its height, and is lifted so that a tilted model rests ON the surface
# instead of sinking into it (with no spin the result is exactly Transform3D(Basis(UP, yaw), at)).
func xform(box: AABB, yaw: float, at: Vector3) -> Transform3D:
    var b: Basis = Basis(Vector3.UP, yaw) * basis()
    var pivot = Vector3(0.0, box.get_center().y, 0.0)
    var lo = 1e9
    for i in 8:
        lo = minf(lo, (b * (box.get_endpoint(i) - pivot)).y)
    var lift = box.position.y - (pivot.y + lo)
    return Transform3D(b, at + pivot - b * pivot + Vector3(0.0, lift, 0.0))
