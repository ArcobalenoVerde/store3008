extends Node
# Day = fluorescent lights on. Night = lights die.
# The game runs in weeks of 7 days. On the hunt day of every week (day 5) the employees hunt
# the player (see hunt.gd). `day` keeps counting up forever; week_day() is the 1..7 number
# shown at the top of the screen.

signal night_started
signal day_started

@export var day_length := 480.0   # real seconds per full cycle
@export var days_per_week := 7     # the day counter at the top runs 1..days_per_week, then starts over
@export var hunt_day := 5          # which day of the week the employees hunt you
var t = 0.05                      # 0..1, 0 = 06:00
var is_night = false
var day = 1                       # counts up each morning
var env: Environment

func _ready() -> void:
    _set_night(false)

func _process(delta: float) -> void:
    t = fmod(t + delta / day_length, 1.0)
    var night = t >= 0.6
    if night != is_night:
        _set_night(night)

func _set_night(n: bool) -> void:
    if is_night and not n:
        day += 1
    is_night = n
    for l in get_tree().get_nodes_in_group("store_lights"):
        l.visible = not n
    if env:
        env.ambient_light_energy = 0.02 if n else 0.5
        env.fog_density = 0.08 if n else 0.04
    if n:
        night_started.emit()
    else:
        day_started.emit()

# 1, 2, 3... counts up forever (every hunt day is tougher than the last).
func week() -> int:
    return floori(float(day - 1) / float(days_per_week)) + 1

# 1..days_per_week
func week_day() -> int:
    return (day - 1) % days_per_week + 1

func is_hunt_day() -> bool:
    return week_day() == hunt_day

# How many mornings until the next hunt day (0 = today is a hunt day).
func days_until_hunt() -> int:
    return posmod(hunt_day - week_day(), days_per_week)

func time_string() -> String:
    var h = fmod(6.0 + t * 24.0, 24.0)
    return "%02d:%02d" % [int(h), int((h - int(h)) * 60.0)]
