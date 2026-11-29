extends Node3D
# A mall of fixed size (MAP_RADIUS), walled in at the edge. It is a NEW random layout every
# launch (and after every death): see new_map(). The world is cut into chunks that are generated
# from the seed as you walk and dropped again when you leave. Cellular noise paints big
# regions, and each chunk is filled with furniture sets that belong together (living
# room, bedroom, lawn, garden, kitchen, bathroom, playroom). No signs, just context.

const GD := preload("res://gamedata.gd")
const FARM := preload("res://farming.gd")
const SAVE := preload("res://save_manager.gd")
const MAP_RADIUS := 40       # the map is (2*MAP_RADIUS+1)^2 chunks: 40 = 81x81 chunks = 1944 x 1944 m (about 2 km square)
const NEW_MAP_ON_DEATH := true   # dying starts a new run: a different random map
const WALL_COLOR := Color(0.1, 0.1, 0.12)
const CHUNK := 24.0          # chunk edge in metres
const SLOT := 12.0           # each chunk holds 2x2 furniture sets
const LOAD_RADIUS := 2       # chunks kept around the player (2 = 5x5 chunks)
const UNLOAD_RADIUS := 3
# Low graphics (see save_manager.gd): at most this many lamp / TV / lantern lights are on at once (the nearest ones),
# none further than LIGHT_FAR metres, and small furniture further than FAR_DRAW metres is not drawn (the fog hides it anyway).
const MAX_LIGHTS_LOW := 6
const LIGHT_FAR := 30.0
const LIGHT_SCAN := 0.4
const FAR_DRAW := 42.0
const EMPTY_CHANCE := 0.12   # chance a slot is left bare
# Circles [x, z, radius] with no random sets. Empty: there is no spawn point any more.
const KEEP_OUT := []

# Cafeterias fill a whole chunk. These chunks (not tied to the spawn, which is chunk 0,0)
# always get one. For more of them in the endless mall raise CAFETERIA_EXTRA_CHANCE
# (e.g. 0.03 = about 1 chunk in 33, never within 2 chunks of the origin).
const CAFE := preload("res://cafeteria.gd")
const CAFETERIA_COUNT := 160  # cafeterias per map (scaled with the map area), at random chunks (see new_map)
const CAFETERIA_EXTRA_CHANCE := 0.0
# The warehouse plot (long steel racks, see warehouse.gd) fills the chunks around the middle of the map:
# 1 = 3x3 chunks = 72 x 72 m, 2 = 5x5 chunks = 120 x 120 m, 0 = none.
const WAREHOUSE := preload("res://warehouse.gd")
const WAREHOUSE_RADIUS := 1
const PAD := 1.2             # display floor margin around each furniture set

const ZONES := ["living", "bedroom", "lawn", "garden", "kitchen", "bathroom", "playroom", "office", "library", "greenhouse", "bar", "storage"]
# Display floors (the set sits on it); the aisles between sets are white marble.
const PLATFORM := {
    "living": Color(0.5, 0.36, 0.22), "bedroom": Color(0.45, 0.34, 0.26),
    "lawn": Color(0.2, 0.5, 0.24), "garden": Color(0.26, 0.4, 0.2),
    "kitchen": Color(0.45, 0.48, 0.5), "bathroom": Color(0.5, 0.66, 0.72),
    "playroom": Color(0.85, 0.65, 0.3), "office": Color(0.42, 0.47, 0.58), "library": Color(0.36, 0.25, 0.2),
    "greenhouse": Color(0.3, 0.5, 0.32), "bar": Color(0.22, 0.18, 0.2), "storage": Color(0.5, 0.5, 0.48),
}
# Back wall behind a set: [side (-1 = -Z, 1 = +Z), color]. Lawn/garden get a low fence instead.
const WALL := {
    "living": [1.0, Color(0.22, 0.15, 0.11)], "bedroom": [-1.0, Color(0.72, 0.68, 0.6)],
    "kitchen": [-1.0, Color(0.82, 0.82, 0.78)], "bathroom": [-1.0, Color(0.7, 0.82, 0.86)],
    "playroom": [-1.0, Color(0.95, 0.85, 0.55)], "office": [-1.0, Color(0.78, 0.8, 0.84)],
    "library": [-1.0, Color(0.32, 0.22, 0.17)], "bar": [-1.0, Color(0.42, 0.16, 0.18)],
    "storage": [-1.0, Color(0.55, 0.55, 0.55)],
}
# Chance that a pot / planter in this kind of room is already growing a fruit plant
# (random stage; some are ready to harvest). Other rooms: PLANT_CHANCE_DEFAULT.
const PLANT_CHANCE := {"garden": 0.8, "greenhouse": 0.85, "lawn": 0.6}
const PLANT_CHANCE_DEFAULT := 0.3

# A set is a list of [piece, x, z, quarter_turns, chance] around the set's centre.
# quarter_turns: 0 faces +Z, 1 faces +X, 2 faces -Z, 3 faces -X. The whole set is
# also rotated at random so no two rooms look the same.
const SETS := {
    "living": [
        [["rug", 0, 0, 0, 1.0], ["sofa", 0, -1.9, 0, 1.0], ["coffee_table", 0, 0, 0, 1.0], ["glass_table", 2.9, 2.0, 0, 0.5],
         ["tv_stand", 0, 2.3, 2, 1.0], ["armchair", -2.3, 0.2, 1, 0.7], ["armchair", 2.3, 0.2, 3, 0.7],
         ["lamp", -1.9, -2.3, 0, 0.8], ["shelf", 2.8, -2.4, 0, 0.7], ["tall_plant", -3.0, 1.9, 0, 0.5]],
        [["rug", 0, 0, 0, 1.0], ["sofa", 0, -1.6, 0, 1.0], ["coffee_table", 0, 0.2, 0, 1.0],
         ["armchair", -2.2, 0, 1, 1.0], ["armchair", 2.2, 0, 3, 0.8], ["glass_table", 2.7, 2.3, 0, 0.55], ["shelf", -1.0, 2.6, 2, 1.0],
         ["shelf", 0.6, 2.6, 2, 0.8], ["lamp", 2.4, -2.0, 0, 1.0], ["footstool", 0.0, 1.5, 0, 0.6]],
        [["rug", 0.5, 0.3, 0, 1.0], ["corner_sofa", 0, 0, 0, 1.0], ["coffee_table", 0.75, 0.9, 0, 1.0],
         ["tv_stand", 0.6, 3.0, 2, 1.0], ["lamp", -2.0, -1.4, 0, 0.8], ["tall_plant", 2.2, -1.4, 0, 0.7],
         ["footstool", 1.9, 0.6, 3, 0.6]],
        [["long_rug", 0, 0.3, 0, 1.0], ["short_couch", 0, -1.5, 0, 1.0], ["short_couch", -2.5, 0.3, 1, 0.8],
         ["coffee_table", 0, 0.4, 0, 1.0], ["table", 0, 2.4, 2, 1.0], ["tv", 0, 2.4, 2, 1.0, 0.8],
         ["beanbag", 2.4, 1.4, 3, 0.7], ["nightstand", -2.4, -1.5, 0, 0.8], ["table_lamp", -2.4, -1.5, 0, 0.9, 0.55],
         ["small_bookshelf", 2.2, -1.6, 0, 0.7]],
    ],
    "bedroom": [
        [["rug", 0, 0.2, 0, 1.0], ["bed", 0, -0.3, 0, 1.0], ["nightstand", -1.0, -1.3, 0, 1.0],
         ["nightstand", 1.0, -1.3, 0, 0.8], ["lamp", -1.9, -1.4, 0, 0.9], ["wardrobe", -3.2, 0.6, 1, 0.9],
         ["bed", 2.0, -0.3, 0, 0.3], ["table_lamp", 1.0, -1.3, 0, 0.6, 0.55]],
        [["bed", -1.2, 0, 0, 1.0], ["bed", 1.2, 0, 0, 1.0], ["nightstand", 0, -0.8, 0, 1.0],
         ["wardrobe", 0, -2.6, 0, 1.0], ["lamp", 2.6, -0.8, 0, 0.8], ["rug", 0, 1.8, 0, 0.8],
         ["chair", -2.6, 1.6, 0, 0.5], ["table_lamp", 0, -0.8, 0, 0.7, 0.55], ["mirror", 2.6, 1.2, 3, 0.5]],
        [["rug", 0, 0.4, 0, 1.0], ["queen_bed", 0, -0.3, 0, 1.0], ["nightstand", -1.4, -1.3, 0, 1.0],
         ["nightstand", 1.4, -1.3, 0, 1.0], ["table_lamp", -1.4, -1.3, 0, 0.9, 0.55],
         ["table_lamp", 1.4, -1.3, 0, 0.7, 0.55], ["wardrobe", -3.1, 0.5, 1, 0.9],
         ["footstool", 0, 1.6, 0, 0.8], ["mirror", 3.0, 0.4, 3, 0.6]],
        [["bunk_bed", -0.8, 0, 0, 1.0], ["bunk_bed", 0.8, 0, 0, 0.8], ["nightstand", 2.0, -0.8, 0, 0.8],
         ["table_lamp", 2.0, -0.8, 0, 0.6, 0.55], ["blahaj", 0, 1.5, 0, 0.6], ["beanbag", -2.3, 1.2, 0, 0.7],
         ["small_plant", -2.4, -0.8, 0, 0.5]],
    ],
    "lawn": [
        [["parasol_table", 0, 0, 0, 1.0], ["lawn_chair", 0, 1.15, 2, 0.9], ["lawn_chair", 0, -1.15, 0, 0.9],
         ["lawn_chair", -1.15, 0, 1, 0.9], ["lawn_chair", 1.15, 0, 3, 0.7], ["grill", 3.2, -1.2, 3, 0.8],
         ["planter", -3.0, 1.4, 0, 0.6]],
        [["bench", 0, -1.6, 0, 1.0], ["bench", 0, 1.6, 2, 1.0], ["lamp", 2.2, 0, 0, 0.8],
         ["lawn_chair", -2.6, 0, 1, 0.6], ["planter", -2.4, -2.0, 0, 0.5]],
        [["picnic_table", 0, 0, 0, 1.0], ["lantern", 0, 0, 0, 0.7, 0.8], ["worklight", 2.8, -1.2, 0, 0.7],
         ["small_bench", -2.2, 1.4, 2, 0.6], ["grill", -3.0, -1.0, 1, 0.7], ["planter", 2.6, 1.6, 0, 0.6],
         ["wooden_fence", 0, -2.5, 0, 0.7]],
    ],
    "garden": [
        [["birdbath", 0, 0, 0, 1.0], ["flower_bed", -1.4, -1.3, 0, 1.0], ["flower_bed", 1.4, -1.3, 0, 1.0],
         ["flower_bed", -1.4, 1.3, 0, 0.9], ["flower_bed", 1.4, 1.3, 0, 0.9], ["planter", -3.2, 0, 0, 0.8],
         ["planter", 3.2, 0, 0, 0.8], ["bench", 0, 3.2, 2, 0.6]],
        [["flower_bed", 0, -1.8, 0, 1.0], ["planter", -1.8, -1.8, 0, 0.9], ["planter", 1.8, -1.8, 0, 0.9],
         ["bench", 0, 0.4, 0, 1.0], ["planter", -2.4, 1.6, 0, 0.8], ["planter", 2.4, 1.6, 0, 0.8],
         ["birdbath", 0, 2.4, 0, 0.6]],
        [["small_tree", 0, 0, 0, 1.0], ["planter", -1.6, -0.4, 0, 1.0], ["planter", 1.6, -0.4, 0, 1.0],
         ["pot", -0.8, 1.5, 0, 1.0], ["pot", 0, 1.7, 0, 1.0], ["pot", 0.8, 1.5, 0, 1.0],
         ["small_planter", 0, -2.0, 0, 1.0], ["small_bench", 2.8, 1.4, 2, 0.6], ["tall_plant", -2.8, 1.4, 0, 0.6]],
        [["flower_bed", 0, -1.6, 0, 1.0], ["small_planter", -1.2, 0.2, 0, 1.0], ["small_planter", 1.2, 0.2, 0, 1.0],
         ["small_planter", -1.2, 1.1, 0, 0.9], ["small_planter", 1.2, 1.1, 0, 0.9], ["pot", 0, 0.8, 0, 1.0],
         ["pot", -2.4, -0.3, 0, 0.7], ["pot", 2.4, -0.3, 0, 0.7], ["birdbath", 0, 2.6, 0, 0.6]],
    ],
    "kitchen": [
        [["fridge", -2.2, -1.6, 0, 1.0], ["counter", -1.0, -1.6, 0, 1.0], ["stove", 0, -1.6, 0, 1.0],
         ["counter", 1.0, -1.6, 0, 1.0], ["counter", 2.2, -1.6, 0, 0.7], ["table", 0, 1.2, 0, 1.0],
         ["chair", -0.4, 0.3, 0, 0.9], ["chair", 0.4, 0.3, 0, 0.9], ["chair", -0.4, 2.1, 2, 0.8],
         ["chair", 0.4, 2.1, 2, 0.8], ["microwave", -1.0, -1.6, 0, 0.7, 0.95], ["toaster", 1.0, -1.6, 0, 0.6, 0.95]],
        [["counter", -2.0, -1.8, 0, 1.0], ["counter", -0.8, -1.8, 0, 1.0], ["stove", 0.4, -1.8, 0, 1.0],
         ["fridge", 3.0, -1.5, 3, 1.0], ["counter", -0.6, 0.8, 2, 1.0], ["counter", 0.6, 0.8, 2, 1.0],
         ["chair", -0.6, 1.7, 2, 0.8], ["chair", 0.6, 1.7, 2, 0.8], ["microwave", -2.0, -1.8, 0, 0.7, 0.95],
         ["toaster", -0.8, -1.8, 0, 0.6, 0.95]],
    ],
    "bathroom": [
        [["bathtub", 0, -1.6, 0, 1.0], ["toilet", -2.2, -1.7, 0, 1.0], ["sink", 2.0, -1.8, 0, 1.0],
         ["sink", 3.0, -1.8, 0, 0.5], ["shelf", 0, 1.6, 2, 0.7], ["lamp", -2.4, 1.0, 0, 0.5],
         ["mirror", 2.0, -2.5, 0, 0.8]],
        [["sink", -2.0, -1.5, 0, 1.0], ["sink", -0.9, -1.5, 0, 1.0], ["sink", 0.2, -1.5, 0, 0.8],
         ["toilet", 1.6, -1.7, 0, 1.0], ["toilet", 2.6, -1.7, 0, 0.8], ["bathtub", -1.0, 1.8, 0, 0.6],
         ["shelf", 2.5, 1.9, 2, 0.7], ["mirror", -0.9, -2.3, 0, 0.8]],
    ],
    "playroom": [
        [["playmat", 0, 0, 0, 1.0], ["kids_table", 0, 0, 0, 1.0], ["kids_chair", 0, 0.8, 2, 1.0],
         ["kids_chair", 0, -0.8, 0, 1.0], ["kids_chair", -0.8, 0, 1, 0.8], ["kids_chair", 0.8, 0, 3, 0.8],
         ["toy_box", 2.9, -1.4, 3, 1.0], ["blocks", -1.8, 1.6, 0, 0.9], ["blocks", 1.7, 1.7, 1, 0.7]],
        [["toy_box", -0.9, -1.7, 0, 1.0], ["toy_box", 0.3, -1.7, 0, 0.9], ["shelf", 2.0, -1.8, 0, 0.8],
         ["playmat", 0, 0.6, 0, 1.0], ["blocks", -0.8, 0.6, 0, 1.0], ["blocks", 0.7, 0.3, 0, 0.8],
         ["kids_chair", 1.5, 1.0, 3, 0.8], ["kids_table", -2.0, 1.8, 0, 0.6]],
        [["playmat", 0, 0, 0, 1.0], ["beanbag", -1.8, 0.2, 0, 1.0], ["beanbag", 1.8, 0.4, 0, 0.9],
         ["blahaj", 0.2, 0.2, 0, 0.9, 0.02], ["toy_box", 0, -1.9, 0, 1.0], ["blocks", -0.8, 0.9, 0, 0.9],
         ["box_tv", 2.8, -1.6, 0, 0.7]],
    ],
    "office": [
        [["office_desk", 0, -1.3, 0, 1.0], ["office_chair", 0, -0.3, 2, 1.0], ["table_lamp", -0.6, -1.3, 0, 0.8, 0.75],
         ["small_bookshelf", 2.0, -1.5, 0, 0.9], ["tall_plant", -2.0, -1.4, 0, 0.7], ["box_tv", 0.5, -1.3, 0, 0.5, 0.75]],
        [["office_desk", -1.0, -1.3, 0, 1.0], ["office_desk", 1.0, -1.3, 0, 1.0], ["office_chair", -1.0, -0.3, 2, 1.0],
         ["office_chair", 1.0, -0.3, 2, 0.9], ["bookshelf", 3.0, -1.0, 3, 0.8], ["table_lamp", -1.6, -1.3, 0, 0.7, 0.75],
         ["small_plant", 0.2, -1.3, 0, 0.6, 0.75], ["tv", 1.0, -1.3, 0, 0.5, 0.75]],
    ],
    "library": [
        [["rug", 0, 0.6, 0, 1.0], ["bookshelf", -2.1, -2.2, 0, 1.0], ["bookshelf", -0.7, -2.2, 0, 1.0],
         ["bookshelf", 0.7, -2.2, 0, 1.0], ["bookshelf", 2.1, -2.2, 0, 0.9], ["armchair", -1.2, 0.8, 0, 1.0],
         ["armchair", 1.2, 0.8, 0, 0.8], ["ladder", 3.4, -2.0, 0, 0.6]],
        [["small_bookshelf", -1.6, -1.2, 0, 1.0], ["small_bookshelf", -0.5, -1.2, 0, 1.0],
         ["small_bookshelf", 0.6, -1.2, 0, 1.0], ["small_bookshelf", 1.7, -1.2, 0, 0.8], ["table", 0, 1.6, 0, 1.0],
         ["chair", -0.5, 2.55, 2, 0.9], ["chair", 0.5, 2.55, 2, 0.9], ["table_lamp", 0, 1.6, 0, 0.8, 0.8],
         ["stepladder", 2.6, 0.4, 0, 0.5]],
    ],
    "greenhouse": [
        [["small_tree", -2.6, -1.6, 0, 0.8], ["small_planter", -1.2, -1.6, 0, 1.0], ["small_planter", 0.2, -1.6, 0, 1.0],
         ["small_planter", 1.6, -1.6, 0, 1.0], ["pot", -1.6, 0.2, 0, 1.0], ["pot", -0.8, 0.2, 0, 1.0],
         ["pot", 0.0, 0.2, 0, 1.0], ["pot", 0.8, 0.2, 0, 1.0], ["pot", 1.6, 0.2, 0, 0.9],
         ["planter", -2.2, 1.6, 0, 1.0], ["planter", 2.2, 1.6, 0, 0.9], ["tall_plant", 0, 1.8, 0, 0.6]],
        [["small_planter", -1.0, -1.2, 0, 1.0], ["small_planter", 1.0, -1.2, 0, 1.0], ["small_planter", -1.0, -0.3, 0, 1.0],
         ["small_planter", 1.0, -0.3, 0, 1.0], ["small_planter", -1.0, 0.6, 0, 0.9], ["small_planter", 1.0, 0.6, 0, 0.9],
         ["planter", -2.6, 0.2, 0, 1.0], ["planter", 2.6, 0.2, 0, 1.0], ["small_plant", 0, -0.4, 0, 0.6],
         ["tall_plant", 0, 1.9, 0, 0.6]],
    ],
    "bar": [
        [["counter", -1.3, -1.6, 0, 1.0], ["counter", -0.1, -1.6, 0, 1.0], ["counter", 1.1, -1.6, 0, 1.0],
         ["counter", 2.3, -1.6, 0, 0.8], ["bar_stool", -1.3, -0.8, 2, 0.9], ["bar_stool", -0.1, -0.8, 2, 0.9],
         ["bar_stool", 1.1, -0.8, 2, 0.9], ["bar_stool", 2.3, -0.8, 2, 0.6], ["bar_table", -2.0, 1.6, 0, 0.9],
         ["bar_chair", -2.0, 2.4, 2, 0.8], ["lantern", -0.1, -1.6, 0, 0.7, 0.95], ["stool", 2.9, 0.6, 0, 0.6]],
        [["bar_table", 0, 0, 0, 1.0], ["bar_stool", -0.7, 0, 1, 0.9], ["bar_stool", 0.7, 0, 3, 0.9],
         ["bar_stool", 0, 0.7, 2, 0.9], ["bar_stool", 0, -0.7, 0, 0.9], ["lantern", 0, 0, 0, 0.8, 1.05],
         ["bar_table", 2.6, 0.4, 0, 0.7], ["bar_chair", 2.6, 1.2, 2, 0.8], ["bar_chair", 2.6, -0.4, 0, 0.7]],
    ],
    "storage": [
        [["pallet", -1.4, -1.0, 0, 1.0], ["pallet", 0.1, -1.0, 0, 0.9], ["heavy_box", -1.4, -1.0, 0, 0.9, 0.15],
         ["heavy_box", 0.1, -1.0, 0, 0.5, 0.15], ["ladder", 2.2, -1.8, 0, 0.8], ["stepladder", 2.0, 0.6, 0, 0.7],
         ["mannequin", -2.6, 0.8, 0, 0.6], ["wooden_fence", 0, 1.8, 0, 0.7]],
        [["door", -1.5, -1.5, 0, 1.0], ["door", 0, -1.5, 0, 0.8], ["door", 1.5, -1.5, 0, 0.6],
         ["wooden_fence", -1.0, 0.5, 0, 1.0], ["wooden_fence", 1.1, 0.5, 0, 0.8], ["mannequin", -1.2, 1.8, 2, 0.7],
         ["mannequin", 0, 1.8, 2, 0.6], ["mannequin", 1.2, 1.8, 2, 0.5], ["heavy_box", 2.8, -0.2, 0, 0.6]],
    ],
}

# Food that sits on furniture. Spots are local to the piece: [x, height of the surface, z].
const TOP_FOODS := {
    "living": ["Pizza", "Burger", "Fries", "Pizza", "Burger"],
    "kitchen": ["Milk", "Milk", "Soda", "Soda", "Juice", "Water bottle", "Bread", "Canned beans", "Cereal", "Chips", "Apple", "Cheese",
        "Banana", "Orange", "Apple", "Pear", "Peach", "Lemon", "Grapes", "Strawberry"],
}
const TOPS := {
    "living": {
        "coffee_table": {"chance": 0.65, "spots": [Vector3(-0.28, 0.2, 0.0), Vector3(0.28, 0.2, 0.05)]},
        "shelf": {"chance": 0.35, "spots": [Vector3(-0.4, 0.02, 0.0), Vector3(0.4, 0.02, 0.0), Vector3(0.0, 0.52, 0.0), Vector3(-0.45, -0.48, 0.0), Vector3(0.45, 0.52, 0.0)]},
        "glass_table": {"chance": 0.5, "spots": [Vector3(-0.35, 0.4, 0.0), Vector3(0.35, 0.4, 0.05)]},
        "sofa": {"chance": 0.25, "spots": [Vector3(0.45, 0.07, 0.12)]},
        "armchair": {"chance": 0.2, "spots": [Vector3(0.0, 0.07, 0.1)]},
    },
    "kitchen": {
        "counter": {"chance": 0.7, "spots": [Vector3(-0.45, 0.475, 0.0), Vector3(0.45, 0.475, 0.05)]},
        "table": {"chance": 0.6, "spots": [Vector3(-0.45, 0.4, 0.0), Vector3(0.0, 0.4, 0.15), Vector3(0.45, 0.4, -0.05)]},
    },
}
const TV_ON_CHANCE := 0.4

var player        # set by main.gd before add_child
var noise = FastNoiseLite.new()
var world_seed := 0
var cafe_chunks: Array = []
var chunks = {}  # Vector2i -> chunk root Node3D
var removed = {} # uid -> true, for things the player grabbed/dismantled
var removed_food = {} # uid -> true, the food part of `removed`: it is forgotten again every week (restock_food)
var states = {}  # uid -> bool, lamps/TVs/lights (on) and fridges (open) the player switched
var plants = {}  # uid -> plant state of a pot/planter generated by the mall (see farming.gd)
var decor = {}   # furniture uid -> Array of food items the player put down on it (see decor.gd)
var decor_n = 0
var day = 1      # set by main.gd every morning; cafeteria food ids depend on it
var queue: Array = []
var building := false      # a chunk is being built right now, a bit each frame (see _build_chunk)
var light_t := 0.0
var center_chunk = Vector2i(1000000, 1000000)
var floor_mat: StandardMaterial3D
var floor_mesh = PlaneMesh.new()
var floor_shape = BoxShape3D.new()

# Roll a brand new map: new seed (zones, furniture, cafeterias all change).
func new_map() -> void:
    world_seed = randi()
    noise.seed = world_seed
    cafe_chunks.clear()
    var tries = 0
    while cafe_chunks.size() < CAFETERIA_COUNT and tries < 2000:
        tries += 1
        var c = Vector2i(randi_range(-MAP_RADIUS, MAP_RADIUS), randi_range(-MAP_RADIUS, MAP_RADIUS))
        if not cafe_chunks.has(c):
            cafe_chunks.append(c)

func in_map(c: Vector2i) -> bool:
    return absi(c.x) <= MAP_RADIUS and absi(c.y) <= MAP_RADIUS

# How many chunks the walled map has ((2*MAP_RADIUS+1)^2).
func chunk_count() -> int:
    return (2 * MAP_RADIUS + 1) * (2 * MAP_RADIUS + 1)

# Half the width of the walled map in metres (the walls stand just inside this).
func half_size() -> float:
    return (MAP_RADIUS + 0.5) * CHUNK

# A random spot on the map, `margin` metres from the walls.
func random_point(margin: float = 8.0) -> Vector3:
    var h = half_size() - margin
    return Vector3(randf_range(-h, h), 0.0, randf_range(-h, h))

func _ready() -> void:
    new_map()
    noise.noise_type = FastNoiseLite.TYPE_CELLULAR
    noise.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
    noise.frequency = 0.21
    floor_mesh.size = Vector2(CHUNK, CHUNK)
    floor_shape.size = Vector3(CHUNK, 1.0, CHUNK)
    center_chunk = _chunk_of(player.global_position if player else Vector3.ZERO)
    _update_streaming(true)

func _process(_d: float) -> void:
    if player == null:
        return
    var c = _chunk_of(player.global_position)
    if c != center_chunk:
        center_chunk = c
        _update_streaming(false)
    _update_lights(_d)
    # New chunks are built a little each frame (one furniture set per frame) so walking never hitches.
    if not queue.is_empty() and not building:
        var n: Vector2i = queue.pop_front()
        if not chunks.has(n):
            building = true
            await _build_chunk(n, true)
            building = false

# A chunk counts as ready once all of its furniture has been built (employees only wake up in ready chunks).
func chunk_ready(p: Vector3) -> bool:
    var r = chunks.get(_chunk_of(p))
    return r != null and bool(r.get_meta("built", false))

# Lamps, TVs and lanterns each carry a real light. Low graphics keeps only the nearest few on.
func _update_lights(delta: float) -> void:
    light_t -= delta
    if light_t > 0.0 or player == null:
        return
    light_t = LIGHT_SCAN
    var low: bool = SAVE.low_graphics
    var pp: Vector3 = player.global_position
    var cand: Array = []
    for l in get_tree().get_nodes_in_group("cull_lights"):
        if not is_instance_valid(l) or not l.is_inside_tree():
            continue
        var b = l.get_parent()
        if b == null or not bool(b.get_meta("on", true)):
            l.visible = false      # the lamp / TV is switched off
            continue
        if not low:
            l.visible = true
            continue
        cand.append([l.global_position.distance_squared_to(pp), l])
    if not low:
        return
    cand.sort_custom(func(a, b): return a[0] < b[0])
    for i in cand.size():
        cand[i][1].visible = i < MAX_LIGHTS_LOW and cand[i][0] < LIGHT_FAR * LIGHT_FAR

# Low graphics: small furniture beyond FAR_DRAW metres is not drawn. Big pieces (floors, platforms, walls) always are.
func _cull_far(root: Node) -> void:
    for m in root.find_children("*", "MeshInstance3D", true, false):
        if m.mesh != null and m.get_aabb().size.length() < 6.0:
            m.visibility_range_end = FAR_DRAW

# Jump somewhere else: make the chunks around `pos` right now so there is a floor to land on.
func load_around(pos: Vector3) -> void:
    center_chunk = _chunk_of(pos)
    _update_streaming(true)

# Death: the mall forgets everything you did (grabbed things, switches, plants) and is rebuilt.
func reset_world() -> void:
    if NEW_MAP_ON_DEATH:
        new_map()
    removed.clear()
    removed_food.clear()
    states.clear()
    plants.clear()
    decor.clear()
    queue.clear()
    for c in chunks.keys():
        chunks[c].queue_free()
    chunks.clear()

# ---- saving (save_manager.gd): the mall itself is made again from the seed, so only the seed and
# what you changed (grabbed furniture, switches, plants, food you put down) are kept ----
func to_save() -> Dictionary:
    return {
        "seed": world_seed, "cafe": cafe_chunks.duplicate(),
        "removed": removed.duplicate(), "removed_food": removed_food.duplicate(),
        "states": states.duplicate(), "plants": plants.duplicate(true),
        "decor": decor.duplicate(true), "decor_n": decor_n, "day": day,
    }

# Swap the whole mall for a saved one. Call load_around() afterwards to build the chunks around the player.
func from_save(d: Dictionary) -> void:
    world_seed = int(d.get("seed", 0))
    noise.seed = world_seed
    cafe_chunks.clear()
    for c in d.get("cafe", []):
        cafe_chunks.append(c)
    removed = d.get("removed", {}).duplicate()
    removed_food = d.get("removed_food", {}).duplicate()
    states = d.get("states", {}).duplicate()
    plants = d.get("plants", {}).duplicate(true)
    decor = d.get("decor", {}).duplicate(true)
    decor_n = int(d.get("decor_n", 0))
    day = int(d.get("day", 1))
    queue.clear()
    for c in chunks.keys():
        chunks[c].queue_free()
    chunks.clear()
    center_chunk = Vector2i(1000000, 1000000)

func mark_removed(node: Node) -> void:
    if node != null and node.has_meta("uid"):
        removed[str(node.get_meta("uid"))] = true
        if node.has_meta("item"):
            removed_food[str(node.get_meta("uid"))] = true

# Once a week: food you took from furniture and fridges in the mall grows back. Furniture you
# grabbed or dismantled stays gone. Chunks 2+ away are rebuilt right now (so the food is back
# when you walk there); the ones next to you get theirs when you walk away and come back.
func restock_food() -> void:
    for k in removed_food.keys():
        removed.erase(k)
    removed_food.clear()
    for c in chunks.keys():
        if maxi(absi(c.x - center_chunk.x), absi(c.y - center_chunk.y)) >= 2 and not is_cafeteria(c):
            chunks[c].queue_free()
            chunks.erase(c)
            queue.append(c)

# ---- food the player put down on mall furniture (decor.gd) ----
func add_decor(host_uid: String, item: String, pos: Vector3, yaw: float, in_contents: bool) -> int:
    decor_n += 1
    if not decor.has(host_uid):
        decor[host_uid] = []
    decor[host_uid].append({"id": decor_n, "item": item, "pos": pos, "yaw": yaw, "c": in_contents})
    return decor_n

# The player took an item they had put down (Grab or Eat): forget it.
func drop_decor(node: Node) -> void:
    if node == null or not node.has_meta("decor_id"):
        return
    var h = str(node.get_meta("decor_host", ""))
    var id = int(node.get_meta("decor_id"))
    if decor.has(h):
        decor[h] = decor[h].filter(func(d): return int(d["id"]) != id)

# Put the saved items back on a furniture body that was just (re)built.
func apply_decor(body: Node) -> void:
    if body == null or not body.has_meta("uid"):
        return
    var h = str(body.get_meta("uid"))
    if not decor.has(h):
        return
    for d in decor[h]:
        if not GD.FOOD.has(str(d["item"])):
            continue
        var parent: Node = body
        if bool(d["c"]):
            var contents = body.get_node_or_null("Contents")
            if contents == null:
                continue
            parent = contents
        var it = GD.make_food(str(d["item"]))
        parent.add_child(it)
        it.position = d["pos"]
        it.rotation.y = float(d["yaw"])
        it.set_meta("decor_id", int(d["id"]))
        it.set_meta("decor_host", h)
        if bool(d["c"]) and not bool(body.get_meta("open", false)):
            it.collision_layer = 0

# The root node of the loaded chunk under a world position (null if that chunk is not loaded).
func chunk_root_at(p: Vector3):
    return chunks.get(_chunk_of(p))

func _chunk_of(p: Vector3) -> Vector2i:
    return Vector2i(roundi(p.x / CHUNK), roundi(p.z / CHUNK))

func _update_streaming(now: bool) -> void:
    queue.clear()
    for dx in range(-LOAD_RADIUS, LOAD_RADIUS + 1):
        for dz in range(-LOAD_RADIUS, LOAD_RADIUS + 1):
            var c = center_chunk + Vector2i(dx, dz)
            if in_map(c) and not chunks.has(c):
                queue.append(c)
    queue.sort_custom(func(a, b): return (a - center_chunk).length_squared() < (b - center_chunk).length_squared())
    for c in chunks.keys():
        if maxi(absi(c.x - center_chunk.x), absi(c.y - center_chunk.y)) > UNLOAD_RADIUS:
            chunks[c].queue_free()
            chunks.erase(c)
    if now:
        for c in queue:
            _build_chunk(c)
        queue.clear()

func zone_of(c: Vector2i) -> String:
    var v = noise.get_noise_2d(c.x, c.y) * 0.5 + 0.5
    return ZONES[clampi(int(v * ZONES.size()), 0, ZONES.size() - 1)]

func _blocked(g: Vector3) -> bool:
    for k in KEEP_OUT:
        if Vector2(g.x, g.z).distance_to(Vector2(float(k[0]), float(k[1]))) < float(k[2]):
            return true
    return false

func _floor_mat() -> StandardMaterial3D:
    if floor_mat == null:
        floor_mat = StandardMaterial3D.new()
        floor_mat.albedo_color = Color(0.82, 0.82, 0.8)
    return floor_mat

# slow = true: build one furniture set per frame instead of the whole chunk at once (the chunk stays "not built"
# until the last set is in). slow = false builds it all in this one call (first load, teleports).
func _build_chunk(c: Vector2i, slow: bool = false) -> void:
    var root = Node3D.new()
    root.position = Vector3(c.x * CHUNK, 0.0, c.y * CHUNK)
    add_child(root)
    chunks[c] = root
    root.set_meta("uid", "chunk_%d_%d" % [c.x, c.y])   # food put down on the bare floor is remembered under this
    var zone = zone_of(c)

    var ground = StaticBody3D.new()
    var mi = MeshInstance3D.new()
    mi.mesh = floor_mesh
    mi.material_override = _floor_mat()
    ground.add_child(mi)
    var cs = CollisionShape3D.new()
    cs.shape = floor_shape
    cs.position.y = -0.5
    ground.add_child(cs)
    root.add_child(ground)
    _edge_walls(root, c)
    apply_decor(root)   # food the player left on the floor of this chunk

    if is_warehouse(c):
        var wh = WAREHOUSE.new()
        wh.store = self
        wh.chunk = c
        wh.east_edge = (c.x == WAREHOUSE_RADIUS)
        root.add_child(wh)
        root.set_meta("built", true)
        return

    if is_cafeteria(c):
        var cafe = CAFE.new()
        cafe.store = self
        cafe.chunk = c
        cafe.turns = posmod(hash(Vector2i(c.x + 7, c.y * 3 + world_seed)), 4)
        root.add_child(cafe)
        root.set_meta("built", true)
        return

    var rng = RandomNumberGenerator.new()
    rng.seed = (c.x * 73856093) ^ (c.y * 19349663) ^ world_seed
    var variants: Array = SETS[zone]
    var origin = root.position
    var plats: Array = []
    var uid_n = 0
    for sx in 2:
        for sz in 2:
            var bare = rng.randf() < EMPTY_CHANCE
            var variant: Array = variants[rng.randi() % variants.size()]
            var turns = rng.randi() % 4
            var ctr = Vector3((sx - 0.5) * SLOT, 0.0, (sz - 0.5) * SLOT)
            var rb = Basis(Vector3.UP, turns * PI / 2.0)
            var bd = _bounds(variant)
            var bc = Vector2((bd.x + bd.y) * 0.5, (bd.z + bd.w) * 0.5)
            var skip = bare or _blocked(origin + ctr)
            if not skip:
                var pw = bd.y - bd.x + 2.0 * PAD
                var pd = bd.w - bd.z + 2.0 * PAD
                _platform(root, zone, ctr, turns, pw, pd)
                var odd = turns % 2 == 1
                plats.append([ctr.x, ctr.z, (pd if odd else pw) * 0.5, (pw if odd else pd) * 0.5])
            for it in variant:
                var keep = rng.randf() <= float(it[4])
                uid_n += 1
                if skip or not keep:
                    continue
                var uid = "%d_%d_%d" % [c.x, c.y, uid_n]
                if removed.has(uid):
                    continue
                var piece: String = it[0]
                var off = rb * Vector3(float(it[1]) - bc.x, 0.0, float(it[2]) - bc.y)
                var body = GD.make_piece(piece)
                var lift = float(it[5]) if it.size() > 5 else 0.0   # optional 6th value: stands on something this high
                body.position = Vector3(ctr.x + off.x, GD.SIZE[piece].y / 2.0 + lift, ctr.z + off.z)
                body.rotation.y = (turns + int(it[3])) * PI / 2.0
                body.set_meta("uid", uid)
                _decorate(body, piece, zone, uid)
                root.add_child(body)
            if slow:
                await get_tree().process_frame
                if not is_instance_valid(root) or chunks.get(c) != root:
                    return      # the chunk was dropped (you walked away, died or loaded a save) while it was being built
    root.set_meta("built", true)
    if SAVE.low_graphics:
        _cull_far(root)

# Chunks on the rim of the map get a tall wall on the outer side, so you can't leave the map.
func _edge_walls(root: Node3D, c: Vector2i) -> void:
    var e = CHUNK * 0.5 - 0.25
    if c.x == MAP_RADIUS:
        _solid(root, Vector3(0.5, 6.0, CHUNK), Vector3(e, 3.0, 0), WALL_COLOR)
    if c.x == -MAP_RADIUS:
        _solid(root, Vector3(0.5, 6.0, CHUNK), Vector3(-e, 3.0, 0), WALL_COLOR)
    if c.y == MAP_RADIUS:
        _solid(root, Vector3(CHUNK, 6.0, 0.5), Vector3(0, 3.0, e), WALL_COLOR)
    if c.y == -MAP_RADIUS:
        _solid(root, Vector3(CHUNK, 6.0, 0.5), Vector3(0, 3.0, -e), WALL_COLOR)

func is_warehouse(c: Vector2i) -> bool:
    return WAREHOUSE_RADIUS > 0 and maxi(absi(c.x), absi(c.y)) <= WAREHOUSE_RADIUS

func is_cafeteria(c: Vector2i) -> bool:
    if c in cafe_chunks:
        return true
    if CAFETERIA_EXTRA_CHANCE <= 0.0 or maxi(absi(c.x), absi(c.y)) < 2:
        return false
    var h = hash(Vector3i(c.x, c.y, world_seed))
    return float(absi(h) % 1000) / 1000.0 < CAFETERIA_EXTRA_CHANCE

# Remember a lamp/TV/light/fridge the player switched, so it stays that way when the
# chunk is rebuilt.
func remember_state(node: Node) -> void:
    if node == null or not node.has_meta("uid"):
        return
    if node.has_meta("open"):
        states[str(node.get_meta("uid"))] = bool(node.get_meta("open"))
    elif node.has_meta("on"):
        states[str(node.get_meta("uid"))] = bool(node.get_meta("on"))

# Remember what is growing in a generated pot, so it survives the chunk being rebuilt.
func remember_plants(node: Node) -> void:
    if node != null and node.has_meta("uid") and node.has_meta("plants"):
        plants[str(node.get_meta("uid"))] = FARM.state_of(node)

# Food on tables/shelves/sofas, stocked fridges, TVs that start on. Everything is rolled
# from the piece's own uid, so the layout of the mall itself never changes.
func _decorate(body: StaticBody3D, piece: String, zone: String, uid: String) -> void:
    var drng = RandomNumberGenerator.new()
    drng.seed = hash(uid)
    if TOPS.has(zone) and TOPS[zone].has(piece):
        var t: Dictionary = TOPS[zone][piece]
        var foods: Array = TOP_FOODS[zone]
        var n = 0
        for spot in t["spots"]:
            n += 1
            var roll = drng.randf()
            var pick = drng.randi()
            var jx = drng.randf_range(-0.05, 0.05)
            var jz = drng.randf_range(-0.04, 0.04)
            var yaw = drng.randf() * TAU
            var iuid = "%s_t%d" % [uid, n]
            if roll > float(t["chance"]) or removed.has(iuid):
                continue
            var it = GD.make_food(str(foods[pick % foods.size()]))
            var sp: Vector3 = spot
            it.position = sp + Vector3(jx, 0.0, jz)
            it.rotation.y = yaw
            it.set_meta("uid", iuid)
            body.add_child(it)
    if piece == "fridge":
        GD.stock_fridge(body, uid, removed)
    elif piece == "tv_stand" or piece == "tv" or piece == "box_tv":
        GD.set_power(body, drng.randf() < TV_ON_CHANCE)
    elif GD.PLANT_SLOTS.has(piece):
        if plants.has(uid):
            FARM.load_state(body, plants[uid])
        else:
            var st: Array = FARM.random_state(drng, GD.PLANT_SLOTS[piece].size(), float(PLANT_CHANCE.get(zone, PLANT_CHANCE_DEFAULT)))
            plants[uid] = st
            FARM.load_state(body, st)
    if states.has(uid):
        if piece == "fridge":
            GD.set_fridge_open(body, bool(states[uid]))
        elif body.has_meta("glows"):
            GD.set_power(body, bool(states[uid]))
    apply_decor(body)

# Footprint of a set as Vector4(min x, max x, min z, max z) around its own origin.
func _bounds(variant: Array) -> Vector4:
    var b = Vector4(1e9, -1e9, 1e9, -1e9)
    for it in variant:
        var s: Vector3 = GD.SIZE[str(it[0])]
        var hx = s.x * 0.5
        var hz = s.z * 0.5
        if int(it[3]) % 2 == 1:
            hx = s.z * 0.5
            hz = s.x * 0.5
        b.x = minf(b.x, float(it[1]) - hx)
        b.y = maxf(b.y, float(it[1]) + hx)
        b.z = minf(b.z, float(it[2]) - hz)
        b.w = maxf(b.w, float(it[2]) + hz)
    return b

func _spot_ok(spot: Vector3, plats: Array, origin: Vector3) -> bool:
    if _blocked(origin + spot):
        return false
    for p in plats:
        if absf(spot.x - float(p[0])) < float(p[2]) + 0.8 and absf(spot.z - float(p[1])) < float(p[3]) + 0.8:
            return false
    return true

# The showroom floor a set stands on, plus a back wall (or fence outdoors).
func _platform(root: Node3D, zone: String, ctr: Vector3, turns: int, pw: float, pd: float) -> void:
    var holder = Node3D.new()
    holder.position = ctr
    holder.rotation.y = turns * PI / 2.0
    root.add_child(holder)
    holder.add_child(GD._mesh(Vector3(pw, 0.012, pd), Vector3(0, 0.006, 0), PLATFORM[zone]))
    if WALL.has(zone):
        var w: Array = WALL[zone]
        _solid(holder, Vector3(pw, 3.0, 0.2), Vector3(0, 1.5, float(w[0]) * (pd * 0.5 - PAD + 0.3)), w[1])
    if zone == "lawn" or zone == "garden" or zone == "greenhouse":
        var fc = Color(0.62, 0.45, 0.27)
        _solid(holder, Vector3(pw, 0.7, 0.08), Vector3(0, 0.35, -(pd * 0.5 - 0.15)), fc)
        _solid(holder, Vector3(0.08, 0.7, pd - 0.3), Vector3(-(pw * 0.5 - 0.15), 0.35, 0), fc)
        _solid(holder, Vector3(0.08, 0.7, pd - 0.3), Vector3(pw * 0.5 - 0.15, 0.35, 0), fc)

func _solid(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
    var b = StaticBody3D.new()
    b.position = pos
    b.add_child(GD._mesh(size, Vector3.ZERO, color))
    var cs = CollisionShape3D.new()
    var bs = BoxShape3D.new()
    bs.size = size
    cs.shape = bs
    b.add_child(cs)
    parent.add_child(b)
