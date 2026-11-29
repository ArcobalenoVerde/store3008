extends RefCounted
# Save files, the player's name, and the hand-over between the main menu (menu.gd) and the game (main.gd).
#
# Every save is one file, user://saves/<id>.sav, holding two Godot variants one after the other:
# a small header (name, week, day, when it was saved: the menu only reads this) and then the whole game.
# There is only one save: New Game deletes it, saving overwrites it.

const DIR := "user://saves"
const PROFILE := "user://profile.cfg"   # the name you typed on the very first launch
const VERSION := 1

# Filled in by the menu right before it switches to main.tscn (static: they survive the scene change).
static var pending_mode := ""             # "new" or "load" ("" = main.tscn was started on its own: a new game)
static var pending_data: Dictionary = {}  # the game state to load (mode "load")
static var current_id := ""               # the save file the running game writes to ("" = it has none yet)

static func load_player_name() -> String:
    var cf = ConfigFile.new()
    if cf.load(PROFILE) == OK:
        return str(cf.get_value("player", "name", "")).strip_edges()
    return ""

# Low graphics (on by default, so it runs smoothly on mid-range phones). Saved in profile.cfg.
# Static, so every script can read SAVE.low_graphics after load_low_graphics() has been called once.
static var low_graphics := true
static var _gfx_loaded := false

static func load_low_graphics() -> bool:
    if not _gfx_loaded:
        var cf = ConfigFile.new()
        if cf.load(PROFILE) == OK:
            low_graphics = bool(cf.get_value("graphics", "low", true))
        _gfx_loaded = true
    return low_graphics

static func set_low_graphics(v: bool) -> void:
    low_graphics = v
    _gfx_loaded = true
    var cf = ConfigFile.new()
    cf.load(PROFILE)   # keep anything else that is in there
    cf.set_value("graphics", "low", v)
    cf.save(PROFILE)

static func save_player_name(n: String) -> void:
    var cf = ConfigFile.new()
    cf.load(PROFILE)   # keep anything else that is in there
    cf.set_value("player", "name", n)
    cf.save(PROFILE)

static func _path(id: String) -> String:
    return "%s/%s.sav" % [DIR, id]

# There is only ever ONE save: it always has this id (New Game deletes the old one, see delete_all).
static func new_id() -> String:
    return "save"

static func delete_all() -> void:
    for h in list_saves():
        delete(str(h["id"]))

static func make_header(player_name: String, week: int, day: int) -> Dictionary:
    return {"version": VERSION, "name": player_name, "week": week, "day": day, "saved_at": int(Time.get_unix_time_from_system())}

# "Sam  -  Week 2, Day 3  -  2026-11-29 14:05"
static func describe(h: Dictionary) -> String:
    var local = int(h.get("saved_at", 0)) + int(Time.get_time_zone_from_system().get("bias", 0)) * 60
    var stamp = Time.get_datetime_string_from_unix_time(local, true).substr(0, 16)
    return "%s  -  Week %d, Day %d  -  %s" % [str(h.get("name", "Survivor")), int(h.get("week", 1)), int(h.get("day", 1)), stamp]

# Writes the file next to the old one first and swaps it in, so a crash while saving can't wreck the old save.
static func write(id: String, header: Dictionary, body: Dictionary) -> bool:
    DirAccess.make_dir_recursive_absolute(DIR)
    var final = _path(id)
    var tmp = final + ".tmp"
    var f = FileAccess.open(tmp, FileAccess.WRITE)
    if f == null:
        return false
    f.store_var(header)
    f.store_var(body)
    f.close()
    if DirAccess.rename_absolute(tmp, final) == OK:
        return true
    DirAccess.remove_absolute(final)
    return DirAccess.rename_absolute(tmp, final) == OK

static func read_header(id: String) -> Dictionary:
    var f = FileAccess.open(_path(id), FileAccess.READ)
    if f == null:
        return {}
    var h = f.get_var()
    f.close()
    if typeof(h) == TYPE_DICTIONARY:
        return h
    return {}

static func read_body(id: String) -> Dictionary:
    var f = FileAccess.open(_path(id), FileAccess.READ)
    if f == null:
        return {}
    f.get_var()   # the header
    var b = f.get_var()
    f.close()
    if typeof(b) == TYPE_DICTIONARY:
        return b
    return {}

# Every readable save (header + "id"), newest first.
static func list_saves() -> Array:
    var out: Array = []
    if not DirAccess.dir_exists_absolute(DIR):
        return out
    for fn in DirAccess.get_files_at(DIR):
        if not fn.ends_with(".sav"):
            continue
        var id = fn.get_basename()
        var h = read_header(id)
        if h.is_empty():
            continue
        h["id"] = id
        out.append(h)
    out.sort_custom(func(a, b): return int(a.get("saved_at", 0)) > int(b.get("saved_at", 0)))
    return out

static func delete(id: String) -> void:
    DirAccess.remove_absolute(_path(id))
