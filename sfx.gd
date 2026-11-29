extends Node
# Sound effects. YOU provide the audio files: drop them in the sounds/ folder (see sounds/README.txt).
# Any sound whose file is missing is simply skipped, so you can add them one at a time.
# Formats: .ogg (best for Android), .wav or .mp3. Names are matched without the extension.
#
#   day_1 ... day_7   morning music, one per day of the week. It LOOPS until night falls.
#   morning           fallback for any day that has no day_N file
#                     (on the hunt day the hunt music plays instead of the day music)
#   night             night falls (the lights die)
#   hunt_start        the hunt (night) music: it LOOPS for the whole night, i.e. until the morning (every normal night)
#   blood_night       the BLOOD NIGHT music (the swarm night of day 5): LOOPS until the morning. If the file is missing,
#                     hunt_start plays instead
#   employee          your mp3: an employee "talks" to you. Plays from the nearest hunting employee's position (3D sound),
#                     whenever one is within NEAR_RANGE metres, then waits TALK_GAP seconds before the next time
#   hit               an employee gets you
#   hunt_end          the hunt is over (dawn after a night hunt, or the day after the hunt day)

const FOLDER := "res://sounds/"
const EXTS := ["ogg", "wav", "mp3"]
const NAMES := ["day_1", "day_2", "day_3", "day_4", "day_5", "day_6", "day_7", "morning", "night", "hunt_start", "blood_night", "hit", "hunt_end"]
const NEAR_RANGE := 22.0           # an employee starts talking when it is this close (metres)
const TALK_GAP := Vector2(4.0, 9.0) # random pause (seconds) between the end of one line and the next
const TALK_DB := 0.0               # loudness of the employee voice (dB)
const HEAR_DIST := 30.0            # how far away the voice can be heard (metres)
# Volume of each sound in dB (0 = as recorded, -6 = about half as loud). Names not listed play at 0.
const VOLUME := {"hit": 0.0}

var clock
var hunt
var player
var players = {}
var current := ""            # the music that should be playing right now ("" = none)
var voice: AudioStreamPlayer3D = null
var talker = null
var talk_wait = 0.0
var skip_hunt_end := false    # death: the hunt is cut short, so its hunt_end sound must not play

func _ready() -> void:
    add_to_group("sfx")
    for key in NAMES:
        var stream = _find(key)
        if stream != null:
            var p = AudioStreamPlayer.new()
            p.stream = stream
            add_child(p)
            players[key] = p
            if _is_music(key):
                # Music loops by itself; if the file type can't loop, restart it when it ends.
                if "loop" in stream:
                    stream.loop = true
                p.finished.connect(func(): _restart(key))
    var vs = _find("employee")
    if vs != null:
        voice = AudioStreamPlayer3D.new()
        voice.stream = vs
        voice.volume_db = TALK_DB
        voice.unit_size = 8.0
        voice.max_distance = HEAR_DIST
        add_child(voice)
    if clock != null:
        clock.day_started.connect(_on_day)
        clock.night_started.connect(_on_night)
    if hunt != null:
        hunt.hunt_started.connect(_on_hunt_start)
        hunt.hunt_ended.connect(_on_hunt_end)
    # The game starts in the morning of day 1: the clock already announced it before this node existed.
    if clock != null and not clock.is_night:
        _on_day()

# The first of name.ogg / name.wav / name.mp3 that exists in the sounds folder, or null.
func _find(key: String):
    for e in EXTS:
        var path = "%s%s.%s" % [FOLDER, key, e]
        if ResourceLoader.exists(path):
            return load(path)
    return null

func play(key: String, pitch: float = 1.0, db: float = 0.0) -> void:
    var p = players.get(key)
    if p == null:
        return
    p.pitch_scale = pitch
    p.volume_db = db + float(VOLUME.get(key, 0.0))
    p.play()

func _is_music(key: String) -> bool:
    return key.begins_with("day_") or key == "morning" or key == "hunt_start" or key == "blood_night"

# Play one piece of music (any other music stops). Calling it again for the same music does nothing.
func _music(key: String) -> void:
    var p = players.get(key)
    if current == key and p != null and p.playing:
        return
    _stop_music()
    if p != null:
        current = key
        play(key)

func _stop_music() -> void:
    current = ""
    for k in players:
        if _is_music(k):
            players[k].stop()

# The track reached its end: play it again as long as it is still the current music.
func _restart(key: String) -> void:
    if current == key and players.has(key):
        players[key].play()

# Night falls: the day music stops (the hunt music takes over a moment later, see _on_hunt_start).
func _on_night() -> void:
    _stop_music()
    play("night")

# The hunt begins (every night): the hunt music loops until the morning. On Blood Night (the swarm) the
# Blood Night music loops instead.
func _on_hunt_start() -> void:
    if hunt != null and hunt.swarm and players.has("blood_night"):
        _music("blood_night")
    else:
        _music("hunt_start")

# The hunt is over: the hunt music stops, then the hunt_end sound (if you have one) plays.
func _on_hunt_end() -> void:
    if skip_hunt_end:
        skip_hunt_end = false
        return
    if current == "hunt_start" or current == "blood_night":
        _stop_music()
    play("hunt_end")

# You died: the clock goes back to day 1 morning, so every sound is cut and the day 1 music starts again from the beginning.
func reset_audio() -> void:
    for k in players:
        players[k].stop()
    current = ""
    if voice != null:
        voice.stop()
    talk_wait = 3.0
    skip_hunt_end = hunt != null and hunt.active
    if clock != null and not clock.is_night:
        _on_day()

# Morning: that day's music (or the shared "morning" music) loops until night.
# The hunt day (day 5) plays its own day_5 music like any other day: the hunt only starts at night.
func _on_day() -> void:
    var key = "day_%d" % clock.week_day()
    if not players.has(key):
        key = "morning"
    _music(key)

func _process(delta: float) -> void:
    if voice == null:
        return
    # While a line is playing, the voice follows the employee who is saying it.
    if voice.playing:
        if talker != null and is_instance_valid(talker):
            voice.global_position = talker.global_position + Vector3(0, 1.6, 0)
        return
    if hunt == null or player == null or not hunt.active:
        return
    talk_wait -= delta
    if talk_wait > 0.0:
        return
    var best = 999.0
    var nearest = null
    for e in get_tree().get_nodes_in_group("employees"):
        if is_instance_valid(e) and e.visible and bool(e.get("chasing")):
            var d = e.global_position.distance_to(player.global_position)
            if d < best:
                best = d
                nearest = e
    if nearest == null or best > NEAR_RANGE:
        return
    talker = nearest
    voice.global_position = nearest.global_position + Vector3(0, 1.6, 0)
    voice.play()
    talk_wait = randf_range(TALK_GAP.x, TALK_GAP.y)
