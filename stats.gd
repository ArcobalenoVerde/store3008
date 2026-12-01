extends Node
# Survival meters, bag, materials, furniture in hand, and what you know how to build.

const GD := preload("res://gamedata.gd")
const FARM := preload("res://farming.gd")

signal bag_changed
signal died
signal notice(text)
signal gained(piece, mats, extra)   # fired when dismantling gives materials (HUD popup, top right); extra = learn progress, food, plants

const ITEMS := {
    "Canned beans": {"hunger": 30.0},
    "Bread": {"hunger": 20.0},
    "Energy bar": {"hunger": 12.0, "sleep": 10.0},
    "Water bottle": {"thirst": 35.0},
    "Soda": {"thirst": 15.0, "hunger": 5.0, "sleep": 5.0},
    "Coffee": {"thirst": 10.0, "sleep": 20.0},
    "Pizza": {"hunger": 40.0},
    "Burger": {"hunger": 30.0},
    "Fries": {"hunger": 18.0},
    "Milk": {"thirst": 25.0, "hunger": 8.0},
    "Juice": {"thirst": 28.0, "hunger": 4.0},
    "Cheese": {"hunger": 14.0},
    "Apple": {"hunger": 8.0, "thirst": 6.0},
    "Banana": {"hunger": 10.0, "thirst": 3.0},
    "Orange": {"hunger": 7.0, "thirst": 12.0},
    "Pear": {"hunger": 8.0, "thirst": 8.0},
    "Peach": {"hunger": 8.0, "thirst": 9.0},
    "Lemon": {"hunger": 3.0, "thirst": 6.0},
    "Grapes": {"hunger": 6.0, "thirst": 8.0},
    "Strawberry": {"hunger": 5.0, "thirst": 7.0},
    "Cereal": {"hunger": 22.0},
    "Chips": {"hunger": 10.0},
    "Chicken tenders": {"hunger": 28.0},
    "Meatballs": {"hunger": 30.0},
    "Mac & Cheese": {"hunger": 25.0},
    "Veggie medallions": {"hunger": 18.0},
    "Mashed potatoes": {"hunger": 20.0},
    "Garlic toast": {"hunger": 12.0},
    "Med kit": {"health": 50.0},   # healing item: the Use / bag button says Heal
}

const DRINKS := ["Water bottle", "Soda", "Coffee", "Milk", "Juice"]
const HEALING := ["Med kit"]

# The button / prompt word for using an item: Heal, Drink or Eat.
static func verb_of(item: String) -> String:
    if HEALING.has(item):
        return "Heal"
    return "Drink" if DRINKS.has(item) else "Eat"
const MASS := ["Milk", "Juice", "Cheese", "Cereal", "Fries", "Chips", "Grapes", "Bread", "Canned beans", "Mac & Cheese", "Meatballs", "Chicken tenders", "Mashed potatoes", "Veggie medallions", "Garlic toast"]

# "Drank some water", "Drank a soda", "Ate an apple" ...
static func consume_text(item: String) -> String:
    if HEALING.has(item):
        return "Used a %s (+%d health)" % [item.to_lower(), int(ITEMS[item].get("health", 0.0))]
    var verb = "Drank " if DRINKS.has(item) else "Ate "
    var what = item.to_lower()
    if item == "Water bottle":
        what = "some water"
    elif MASS.has(item):
        what = "some " + what
    elif what.substr(0, 1) in ["a", "e", "i", "o", "u"]:
        what = "an " + what
    else:
        what = "a " + what
    return verb + what

var player_name = "Survivor"   # set on the name screen (main.gd)
var health = 100.0
var hunger = 100.0
var thirst = 100.0
var sleep = 100.0
var sleeping = false
var bag = {}
var seeds = {}      # fruit name -> number of seeds
var sel_seed = ""   # the seed Use plants next (pick it in the Bag)
var mats = {"wood": 0, "nails": 0, "screws": 0, "fabric": 0, "glass": 0}
var furn = {}
var known = {}       # pieces you know how to build (GD.START_KNOWN + learned by dismantling)
var dismantled = {}  # times each kind of furniture was dismantled

func _process(delta: float) -> void:
    var k = 0.4 if sleeping else 1.0
    hunger = maxf(0.0, hunger - 0.15 * k * delta)
    thirst = maxf(0.0, thirst - 0.2 * k * delta)
    if sleeping:
        sleep = minf(100.0, sleep + 12.0 * delta)
        if sleep >= 100.0:
            sleeping = false
    else:
        sleep = maxf(0.0, sleep - 0.08 * delta)
    if hunger <= 0.0 or thirst <= 0.0:
        health -= 1.5 * delta
    if sleep <= 0.0:
        health -= 0.5 * delta
    elif hunger > 30.0 and thirst > 30.0:
        health = minf(100.0, health + 0.5 * delta)
    if health <= 0.0:
        reset()
        died.emit()

func _init() -> void:
    _reset_known()

func _reset_known() -> void:
    known.clear()
    dismantled.clear()
    for p in GD.START_KNOWN:
        known[p] = true

func reset() -> void:
    _reset_known()
    health = 100.0
    hunger = 100.0
    thirst = 100.0
    sleep = 100.0
    sleeping = false
    bag.clear()
    seeds.clear()
    sel_seed = ""
    furn.clear()
    for m in mats:
        mats[m] = 0
    bag_changed.emit()

func add_item(item: String, n: int = 1) -> void:
    bag[item] = int(bag.get(item, 0)) + n
    bag_changed.emit()

func use_item(item: String) -> void:
    if not bag.has(item):
        return
    var fx: Dictionary = ITEMS[item]
    if HEALING.has(item) and health >= 99.5:
        notice.emit("Health is already full - keeping the %s" % item.to_lower())   # not used up
        return
    health = minf(100.0, health + float(fx.get("health", 0.0)))
    hunger = minf(100.0, hunger + float(fx.get("hunger", 0.0)))
    thirst = minf(100.0, thirst + float(fx.get("thirst", 0.0)))
    sleep = minf(100.0, sleep + float(fx.get("sleep", 0.0)))
    bag[item] -= 1
    if bag[item] <= 0:
        bag.erase(item)
    # Fruit can drop seeds (farming.gd has the chance for each fruit).
    var found: int = FARM.roll_seeds(item)
    if found > 0:
        add_seed(item, found)
        notice.emit("%s and found %d seed%s" % [consume_text(item), found, "" if found == 1 else "s"])
    else:
        notice.emit(consume_text(item))
    bag_changed.emit()

func take_item(item: String) -> void:
    if not bag.has(item):
        return
    bag[item] -= 1
    if bag[item] <= 0:
        bag.erase(item)
    bag_changed.emit()

func add_seed(fruit: String, n: int = 1) -> void:
    seeds[fruit] = int(seeds.get(fruit, 0)) + n
    if sel_seed == "":
        sel_seed = fruit
    bag_changed.emit()

func take_seed(fruit: String) -> void:
    seeds[fruit] = int(seeds.get(fruit, 0)) - 1
    if int(seeds[fruit]) <= 0:
        seeds.erase(fruit)
        if sel_seed == fruit:
            sel_seed = ""
    bag_changed.emit()

func select_seed(fruit: String) -> void:
    if seeds.has(fruit):
        sel_seed = fruit
        bag_changed.emit()

# The seed Use will plant: the selected one, else the first you have, else "".
func pick_seed() -> String:
    if seeds.has(sel_seed):
        return sel_seed
    for k in seeds:
        return str(k)
    return ""

func add_furn(t: String) -> void:
    furn[t] = int(furn.get(t, 0)) + 1
    bag_changed.emit()

func take_furn(t: String) -> void:
    furn[t] = int(furn.get(t, 0)) - 1
    if furn[t] <= 0:
        furn.erase(t)
    bag_changed.emit()

func add_mats(d: Dictionary) -> void:
    for k in d:
        mats[k] = int(mats.get(k, 0)) + int(d[k])
    bag_changed.emit()

func can_afford(cost: Dictionary) -> bool:
    for k in cost:
        if int(mats.get(k, 0)) < int(cost[k]):
            return false
    return true

func pay(cost: Dictionary) -> void:
    for k in cost:
        mats[k] = int(mats.get(k, 0)) - int(cost[k])
    bag_changed.emit()

func learn(piece: String) -> void:
    known[piece] = true
    bag_changed.emit()

# Dismantle one piece of furniture: materials out, progress toward knowing how to build it.
func dismantle(t: String, extra_in: String = "") -> String:
    add_mats(GD.YIELD[t])
    dismantled[t] = int(dismantled.get(t, 0)) + 1
    var msg = "Dismantled %s: %s" % [t, GD.text_of(GD.YIELD[t])]
    var extra = extra_in
    var need = GD.learn_needed(t)
    if not known.has(t):
        if dismantled[t] >= need:
            learn(t)
            msg += ". Learned how to build it!"
            extra = ("Learned how to build it!  " + extra).strip_edges()
        else:
            msg += " (%d/%d to learn)" % [dismantled[t], need]
            extra = ("(%d/%d to learn)  " % [dismantled[t], need] + extra).strip_edges()
    gained.emit(t, GD.YIELD[t], extra)
    return msg

func dismantle_bag(t: String) -> String:
    if int(furn.get(t, 0)) <= 0:
        return ""
    take_furn(t)
    return dismantle(t)

# ---- saving (save_manager.gd, main.gd _make_save / _apply_save) ----
func to_save() -> Dictionary:
    return {
        "name": player_name, "health": health, "hunger": hunger, "thirst": thirst, "sleep": sleep,
        "bag": bag.duplicate(), "seeds": seeds.duplicate(), "sel_seed": sel_seed,
        "mats": mats.duplicate(), "furn": furn.duplicate(),
        "known": known.duplicate(), "dismantled": dismantled.duplicate(),
    }

# Anything this version of the game does not know (an item that was renamed or removed) is skipped.
func from_save(d: Dictionary) -> void:
    player_name = str(d.get("name", player_name))
    health = clampf(float(d.get("health", 100.0)), 1.0, 100.0)
    hunger = clampf(float(d.get("hunger", 100.0)), 0.0, 100.0)
    thirst = clampf(float(d.get("thirst", 100.0)), 0.0, 100.0)
    sleep = clampf(float(d.get("sleep", 100.0)), 0.0, 100.0)
    sleeping = false
    bag.clear()
    var sb: Dictionary = d.get("bag", {})
    for k in sb:
        if ITEMS.has(k) and int(sb[k]) > 0:
            bag[k] = int(sb[k])
    seeds.clear()
    var ss: Dictionary = d.get("seeds", {})
    for k in ss:
        if FARM.is_fruit(str(k)) and int(ss[k]) > 0:
            seeds[k] = int(ss[k])
    sel_seed = str(d.get("sel_seed", ""))
    if not seeds.has(sel_seed):
        sel_seed = ""
    var sm: Dictionary = d.get("mats", {})
    for m in mats:
        mats[m] = int(sm.get(m, 0))
    furn.clear()
    var sf: Dictionary = d.get("furn", {})
    for k in sf:
        if GD.SIZE.has(k) and int(sf[k]) > 0:
            furn[k] = int(sf[k])
    _reset_known()
    var sk: Dictionary = d.get("known", {})
    for k in sk:
        if GD.SIZE.has(k):
            known[k] = true
    dismantled.clear()
    var sd: Dictionary = d.get("dismantled", {})
    for k in sd:
        dismantled[k] = int(sd[k])
    bag_changed.emit()
