extends RefCounted
# Shared furniture / building data and piece factory.

const ORDER := [
    "floor", "half_floor", "quarter_floor", "wall", "half_wall", "narrow_wall", "stairs", "narrow_stairs", "window_wall", "window_wall_left", "window_wall_right",
    "door_wall", "door_wall_left", "door_wall_right", "door", "glass_window", "ceiling",
    "sofa", "short_couch", "corner_sofa", "armchair", "beanbag", "footstool", "coffee_table", "tv_stand", "tv", "box_tv",
    "rug", "long_rug", "shelf", "bookshelf", "small_bookshelf", "lamp", "table_lamp", "lantern", "worklight", "mirror",
    "bed", "queen_bed", "bunk_bed", "nightstand", "wardrobe", "mannequin",
    "counter", "fridge", "stove", "microwave", "toaster", "table", "glass_table", "chair", "cafe_table", "cafe_chair",
    "office_desk", "office_chair", "bar_table", "bar_chair", "bar_stool", "stool",
    "bathtub", "toilet", "sink",
    "bench", "small_bench", "lawn_chair", "parasol_table", "picnic_table", "grill", "wooden_fence",
    "pot", "small_planter", "planter", "flower_bed", "birdbath", "tall_plant", "small_plant", "small_tree",
    "toy_box", "kids_table", "kids_chair", "blocks", "playmat", "blahaj",
    "pallet", "heavy_box", "ladder", "stepladder",
]
const WOOD := Color(0.72, 0.55, 0.35)
const DARK := Color(0.4, 0.28, 0.18)
const WHITE := Color(0.92, 0.92, 0.9)
const GREY := Color(0.55, 0.56, 0.6)
const BLACK := Color(0.1, 0.1, 0.12)
const METAL := Color(0.72, 0.74, 0.78)
const SOFA_C := Color(0.36, 0.42, 0.58)
const SOFA_D := Color(0.28, 0.33, 0.47)
const ARM_C := Color(0.62, 0.36, 0.3)
const ARM_D := Color(0.5, 0.28, 0.24)
const RED := Color(0.85, 0.25, 0.25)
const BLUE := Color(0.25, 0.5, 0.88)
const YELLOW := Color(0.95, 0.8, 0.25)
const GREEN := Color(0.25, 0.65, 0.3)
const PINK := Color(0.95, 0.5, 0.7)
const SOIL := Color(0.25, 0.17, 0.1)
const TERRA := Color(0.7, 0.38, 0.25)
const STONE := Color(0.62, 0.62, 0.65)
const FRIDGE_C := Color(0.88, 0.9, 0.92)
const FRIDGE_IN := Color(0.78, 0.82, 0.86)
const PLATE := Color(0.96, 0.96, 0.94)

const COLOR := {
    "floor": Color(0.6, 0.55, 0.45), "wall": Color(0.85, 0.82, 0.75), "ceiling": Color(0.8, 0.8, 0.8),
    "half_floor": Color(0.6, 0.55, 0.45), "half_wall": Color(0.85, 0.82, 0.75),
    "quarter_floor": Color(0.6, 0.55, 0.45), "narrow_wall": Color(0.85, 0.82, 0.75),
    "stairs": Color(0.6, 0.55, 0.45), "narrow_stairs": Color(0.6, 0.55, 0.45),
    "glass_window": Color(0.7, 0.88, 1.0),
}
const SIZE := {
    "floor": Vector3(4, 0.1, 4), "wall": Vector3(4, 3, 0.2), "ceiling": Vector3(4, 0.1, 4),
    "half_floor": Vector3(4, 0.1, 2), "half_wall": Vector3(4, 1.5, 0.2),
    "quarter_floor": Vector3(2, 0.1, 2),      # a quarter of a floor tile
    "narrow_wall": Vector3(2, 3, 0.2),        # a wall cut vertically: half as wide, full height
    "stairs": Vector3(4, 3.1, 4),             # a floor tile that climbs one storey (3 m + the 0.1 m floor on top of it)
    "narrow_stairs": Vector3(2, 3.1, 4),      # same stairs, half as wide
    "glass_window": Vector3(1.2, 1.2, 0.04),   # fills the 1.2 x 1.2 m hole of a window wall
    "window_wall": Vector3(4, 3, 0.2), "window_wall_left": Vector3(4, 3, 0.2), "window_wall_right": Vector3(4, 3, 0.2),
    "door_wall": Vector3(4, 3, 0.2), "door_wall_left": Vector3(4, 3, 0.2), "door_wall_right": Vector3(4, 3, 0.2),
    "shelf": Vector3(1.5, 2.0, 0.5), "table": Vector3(1.6, 0.8, 0.9), "chair": Vector3(0.5, 0.9, 0.5),
    "pallet": Vector3(1.2, 0.15, 1.0), "bed": Vector3(1.0, 0.5, 2.0), "lamp": Vector3(0.4, 1.6, 0.4),
    "sofa": Vector3(2.0, 0.9, 0.9), "armchair": Vector3(0.9, 0.9, 0.9), "coffee_table": Vector3(1.1, 0.4, 0.6),
    "tv_stand": Vector3(1.4, 1.1, 0.45), "rug": Vector3(2.4, 0.02, 1.6),
    "nightstand": Vector3(0.5, 0.55, 0.4), "wardrobe": Vector3(1.2, 2.0, 0.6),
    "bench": Vector3(1.6, 0.9, 0.55), "lawn_chair": Vector3(0.7, 0.8, 0.7), "parasol_table": Vector3(1.0, 2.4, 1.0),
    "grill": Vector3(0.8, 1.0, 0.5), "planter": Vector3(0.6, 0.5, 0.6), "flower_bed": Vector3(2.0, 0.5, 0.8),
    "birdbath": Vector3(0.6, 0.8, 0.6),
    "counter": Vector3(1.2, 0.95, 0.65), "fridge": Vector3(0.8, 1.8, 0.75), "stove": Vector3(0.8, 0.95, 0.65),
    "bathtub": Vector3(1.7, 0.6, 0.8), "toilet": Vector3(0.5, 0.8, 0.7), "sink": Vector3(0.7, 0.9, 0.5),
    "toy_box": Vector3(0.9, 0.55, 0.5), "kids_table": Vector3(0.9, 0.5, 0.9), "kids_chair": Vector3(0.35, 0.5, 0.35),
    "blocks": Vector3(0.6, 0.6, 0.6), "playmat": Vector3(2.0, 0.02, 2.0),
    "cafe_table": Vector3(2.4, 0.8, 0.8), "glass_table": Vector3(1.6, 0.8, 0.9), "cafe_chair": Vector3(0.45, 0.85, 0.45),
    "pot": Vector3(0.4, 0.4, 0.4),
    "small_planter": Vector3(0.9, 0.3, 0.32),
    "stool": Vector3(0.4, 0.6, 0.4),
    "bar_stool": Vector3(0.4, 0.85, 0.4),
    "office_chair": Vector3(0.6, 1, 0.6),
    "bar_chair": Vector3(0.45, 1, 0.45),
    "office_desk": Vector3(1.6, 0.75, 0.8),
    "picnic_table": Vector3(1.8, 0.8, 1.5),
    "bar_table": Vector3(0.8, 1.05, 0.8),
    "small_bench": Vector3(0.9, 0.5, 0.4),
    "short_couch": Vector3(1.5, 0.9, 0.9),
    "corner_sofa": Vector3(2.4, 0.9, 2.4),
    "queen_bed": Vector3(1.6, 0.55, 2.1),
    "bunk_bed": Vector3(1, 1.8, 2),
    "beanbag": Vector3(0.9, 0.6, 0.9),
    "footstool": Vector3(0.5, 0.35, 0.5),
    "blahaj": Vector3(0.5, 0.3, 0.9),
    "long_rug": Vector3(3.2, 0.02, 1),
    "microwave": Vector3(0.5, 0.3, 0.38),
    "toaster": Vector3(0.3, 0.2, 0.2),
    "table_lamp": Vector3(0.3, 0.5, 0.3),
    "lantern": Vector3(0.25, 0.4, 0.25),
    "worklight": Vector3(0.5, 0.9, 0.5),
    "tv": Vector3(0.9, 0.6, 0.15),
    "box_tv": Vector3(0.55, 0.5, 0.52),
    "bookshelf": Vector3(1.4, 2.2, 0.4),
    "small_bookshelf": Vector3(1, 1.2, 0.35),
    "door": Vector3(1.2, 2.2, 0.1),
    "ladder": Vector3(0.5, 2.4, 0.1),
    "stepladder": Vector3(0.5, 1, 0.7),
    "mirror": Vector3(0.6, 1.6, 0.3),
    "wooden_fence": Vector3(2, 0.9, 0.1),
    "heavy_box": Vector3(1, 1, 1),
    "mannequin": Vector3(0.65, 1.8, 0.3),
    "tall_plant": Vector3(0.5, 1.6, 0.5),
    "small_plant": Vector3(0.3, 0.4, 0.3),
    "small_tree": Vector3(0.9, 1.8, 0.9),
}
# Walls with a hole, seen from the front (+Z side of the piece): the hole is in the middle, or
# on the left / right. Window hole 1.2 x 1.2 m (sill 0.9 m), door hole 1.2 x 2.2 m.
const WALLS := ["wall", "half_wall", "narrow_wall", "window_wall", "window_wall_left", "window_wall_right", "door_wall", "door_wall_left", "door_wall_right"]
# Stairs: you walk UP towards local -z (the low end is at +z). The picture is 16 solid steps; the collision is one smooth
# wedge (a ramp), so you can just walk up it without having to hop each step. See make_piece.
const RAMPS := ["stairs", "narrow_stairs"]
const STRUCT := {
    "stairs": [
        [Vector3(4, 0.19375, 0.25), Vector3(0, -1.45312, 1.875), Color(0.6, 0.55, 0.45)],
        [Vector3(4, 0.3875, 0.25), Vector3(0, -1.35625, 1.625), Color(0.6, 0.55, 0.45)],
        [Vector3(4, 0.58125, 0.25), Vector3(0, -1.25937, 1.375), Color(0.6, 0.55, 0.45)],
        [Vector3(4, 0.775, 0.25), Vector3(0, -1.1625, 1.125), Color(0.6, 0.55, 0.45)],
        [Vector3(4, 0.96875, 0.25), Vector3(0, -1.06563, 0.875), Color(0.6, 0.55, 0.45)],
        [Vector3(4, 1.1625, 0.25), Vector3(0, -0.96875, 0.625), Color(0.6, 0.55, 0.45)],
        [Vector3(4, 1.35625, 0.25), Vector3(0, -0.87188, 0.375), Color(0.6, 0.55, 0.45)],
        [Vector3(4, 1.55, 0.25), Vector3(0, -0.775, 0.125), Color(0.6, 0.55, 0.45)],
        [Vector3(4, 1.74375, 0.25), Vector3(0, -0.67813, -0.125), Color(0.6, 0.55, 0.45)],
        [Vector3(4, 1.9375, 0.25), Vector3(0, -0.58125, -0.375), Color(0.6, 0.55, 0.45)],
        [Vector3(4, 2.13125, 0.25), Vector3(0, -0.48438, -0.625), Color(0.6, 0.55, 0.45)],
        [Vector3(4, 2.325, 0.25), Vector3(0, -0.3875, -0.875), Color(0.6, 0.55, 0.45)],
        [Vector3(4, 2.51875, 0.25), Vector3(0, -0.29063, -1.125), Color(0.6, 0.55, 0.45)],
        [Vector3(4, 2.7125, 0.25), Vector3(0, -0.19375, -1.375), Color(0.6, 0.55, 0.45)],
        [Vector3(4, 2.90625, 0.25), Vector3(0, -0.09688, -1.625), Color(0.6, 0.55, 0.45)],
        [Vector3(4, 3.1, 0.25), Vector3(0, 0, -1.875), Color(0.6, 0.55, 0.45)],
    ],
    "narrow_stairs": [
        [Vector3(2, 0.19375, 0.25), Vector3(0, -1.45312, 1.875), Color(0.6, 0.55, 0.45)],
        [Vector3(2, 0.3875, 0.25), Vector3(0, -1.35625, 1.625), Color(0.6, 0.55, 0.45)],
        [Vector3(2, 0.58125, 0.25), Vector3(0, -1.25937, 1.375), Color(0.6, 0.55, 0.45)],
        [Vector3(2, 0.775, 0.25), Vector3(0, -1.1625, 1.125), Color(0.6, 0.55, 0.45)],
        [Vector3(2, 0.96875, 0.25), Vector3(0, -1.06563, 0.875), Color(0.6, 0.55, 0.45)],
        [Vector3(2, 1.1625, 0.25), Vector3(0, -0.96875, 0.625), Color(0.6, 0.55, 0.45)],
        [Vector3(2, 1.35625, 0.25), Vector3(0, -0.87188, 0.375), Color(0.6, 0.55, 0.45)],
        [Vector3(2, 1.55, 0.25), Vector3(0, -0.775, 0.125), Color(0.6, 0.55, 0.45)],
        [Vector3(2, 1.74375, 0.25), Vector3(0, -0.67813, -0.125), Color(0.6, 0.55, 0.45)],
        [Vector3(2, 1.9375, 0.25), Vector3(0, -0.58125, -0.375), Color(0.6, 0.55, 0.45)],
        [Vector3(2, 2.13125, 0.25), Vector3(0, -0.48438, -0.625), Color(0.6, 0.55, 0.45)],
        [Vector3(2, 2.325, 0.25), Vector3(0, -0.3875, -0.875), Color(0.6, 0.55, 0.45)],
        [Vector3(2, 2.51875, 0.25), Vector3(0, -0.29063, -1.125), Color(0.6, 0.55, 0.45)],
        [Vector3(2, 2.7125, 0.25), Vector3(0, -0.19375, -1.375), Color(0.6, 0.55, 0.45)],
        [Vector3(2, 2.90625, 0.25), Vector3(0, -0.09688, -1.625), Color(0.6, 0.55, 0.45)],
        [Vector3(2, 3.1, 0.25), Vector3(0, 0, -1.875), Color(0.6, 0.55, 0.45)],
    ],
    "window_wall": [
        [Vector3(1.4, 3, 0.2), Vector3(-1.3, 0, 0), Color(0.85, 0.82, 0.75)],
        [Vector3(1.4, 3, 0.2), Vector3(1.3, 0, 0), Color(0.85, 0.82, 0.75)],
        [Vector3(1.2, 0.9, 0.2), Vector3(0.0, -1.05, 0), Color(0.85, 0.82, 0.75)],
        [Vector3(1.2, 0.9, 0.2), Vector3(0.0, 1.05, 0), Color(0.85, 0.82, 0.75)],
    ],
    "window_wall_left": [
        [Vector3(0.2, 3, 0.2), Vector3(-1.9, 0, 0), Color(0.85, 0.82, 0.75)],
        [Vector3(2.6, 3, 0.2), Vector3(0.7, 0, 0), Color(0.85, 0.82, 0.75)],
        [Vector3(1.2, 0.9, 0.2), Vector3(-1.2, -1.05, 0), Color(0.85, 0.82, 0.75)],
        [Vector3(1.2, 0.9, 0.2), Vector3(-1.2, 1.05, 0), Color(0.85, 0.82, 0.75)],
    ],
    "window_wall_right": [
        [Vector3(2.6, 3, 0.2), Vector3(-0.7, 0, 0), Color(0.85, 0.82, 0.75)],
        [Vector3(0.2, 3, 0.2), Vector3(1.9, 0, 0), Color(0.85, 0.82, 0.75)],
        [Vector3(1.2, 0.9, 0.2), Vector3(1.2, -1.05, 0), Color(0.85, 0.82, 0.75)],
        [Vector3(1.2, 0.9, 0.2), Vector3(1.2, 1.05, 0), Color(0.85, 0.82, 0.75)],
    ],
    "door_wall": [
        [Vector3(1.4, 3, 0.2), Vector3(-1.3, 0, 0), Color(0.85, 0.82, 0.75)],
        [Vector3(1.4, 3, 0.2), Vector3(1.3, 0, 0), Color(0.85, 0.82, 0.75)],
        [Vector3(1.2, 0.8, 0.2), Vector3(0.0, 1.1, 0), Color(0.85, 0.82, 0.75)],
    ],
    "door_wall_left": [
        [Vector3(0.2, 3, 0.2), Vector3(-1.9, 0, 0), Color(0.85, 0.82, 0.75)],
        [Vector3(2.6, 3, 0.2), Vector3(0.7, 0, 0), Color(0.85, 0.82, 0.75)],
        [Vector3(1.2, 0.8, 0.2), Vector3(-1.2, 1.1, 0), Color(0.85, 0.82, 0.75)],
    ],
    "door_wall_right": [
        [Vector3(2.6, 3, 0.2), Vector3(-0.7, 0, 0), Color(0.85, 0.82, 0.75)],
        [Vector3(0.2, 3, 0.2), Vector3(1.9, 0, 0), Color(0.85, 0.82, 0.75)],
        [Vector3(1.2, 0.8, 0.2), Vector3(1.2, 1.1, 0), Color(0.85, 0.82, 0.75)],
    ],
}
# Materials needed to build each piece (you have to know how to build it first).
const COST := {
    "floor": {"wood": 4, "nails": 4},
    "wall": {"wood": 3, "nails": 4, "screws": 2},
    "ceiling": {"wood": 4, "nails": 4},
    "half_floor": {"wood": 2, "nails": 2},
    "half_wall": {"wood": 2, "nails": 2, "screws": 1},
    "quarter_floor": {"wood": 1, "nails": 1},
    "narrow_wall": {"wood": 2, "nails": 2, "screws": 1},
    "stairs": {"wood": 8, "nails": 10, "screws": 4},
    "narrow_stairs": {"wood": 4, "nails": 5, "screws": 2},
    "window_wall": {"wood": 3, "nails": 3, "screws": 2},
    "window_wall_left": {"wood": 3, "nails": 3, "screws": 2},
    "window_wall_right": {"wood": 3, "nails": 3, "screws": 2},
    "door_wall": {"wood": 3, "nails": 3, "screws": 2},
    "door_wall_left": {"wood": 3, "nails": 3, "screws": 2},
    "door_wall_right": {"wood": 3, "nails": 3, "screws": 2},
    "glass_window": {"glass": 2, "nails": 1},   # glass comes from dismantling mirrors
    "shelf": {"wood": 4, "nails": 6, "screws": 4},
    "table": {"wood": 3, "nails": 4, "screws": 3},
    "glass_table": {"glass": 3, "screws": 4, "nails": 2},   # glass comes from dismantling mirrors / other glass tables
    "chair": {"wood": 2, "nails": 3, "screws": 2},
    "pallet": {"wood": 3, "nails": 5},
    "bed": {"wood": 4, "nails": 4, "screws": 4, "fabric": 3},
    "lamp": {"screws": 2, "nails": 1, "fabric": 1},
    "sofa": {"wood": 4, "nails": 4, "screws": 3, "fabric": 5},
    "armchair": {"wood": 3, "nails": 3, "screws": 2, "fabric": 3},
    "coffee_table": {"wood": 3, "nails": 3, "screws": 2},
    "tv_stand": {"wood": 4, "nails": 5, "screws": 4},
    "rug": {"fabric": 4},
    "nightstand": {"wood": 2, "nails": 3, "screws": 1},
    "wardrobe": {"wood": 6, "nails": 6, "screws": 5},
    "bench": {"wood": 4, "nails": 5, "screws": 3},
    "lawn_chair": {"wood": 2, "nails": 2, "screws": 2, "fabric": 2},
    "parasol_table": {"wood": 3, "nails": 3, "screws": 3, "fabric": 3},
    "grill": {"nails": 2, "screws": 4},
    "planter": {"wood": 2, "nails": 2},
    "flower_bed": {"wood": 4, "nails": 4},
    "birdbath": {"wood": 2, "nails": 2, "screws": 1},
    "counter": {"wood": 4, "nails": 4, "screws": 4},
    "fridge": {"nails": 2, "screws": 6},
    "stove": {"nails": 2, "screws": 5},
    "bathtub": {"wood": 2, "nails": 3, "screws": 4},
    "toilet": {"nails": 1, "screws": 3},
    "sink": {"wood": 2, "nails": 2, "screws": 3},
    "toy_box": {"wood": 3, "nails": 4},
    "kids_table": {"wood": 2, "nails": 3, "screws": 2},
    "kids_chair": {"wood": 1, "nails": 2, "screws": 1},
    "blocks": {"wood": 2, "nails": 1},
    "playmat": {"fabric": 3},
    "cafe_table": {"wood": 3, "nails": 4, "screws": 3},
    "cafe_chair": {"wood": 2, "nails": 2, "screws": 2},
    "pot": {"wood": 1, "nails": 1},
    "small_planter": {"wood": 2, "nails": 2},
    "stool": {"wood": 1, "nails": 2, "screws": 1},
    "bar_stool": {"wood": 1, "nails": 2, "screws": 2},
    "office_chair": {"screws": 4, "nails": 2, "fabric": 2},
    "bar_chair": {"wood": 2, "nails": 2, "screws": 2},
    "office_desk": {"wood": 4, "nails": 4, "screws": 4},
    "picnic_table": {"wood": 6, "nails": 6, "screws": 4},
    "bar_table": {"wood": 2, "nails": 2, "screws": 2},
    "small_bench": {"wood": 2, "nails": 3, "screws": 1},
    "short_couch": {"wood": 3, "nails": 3, "screws": 2, "fabric": 4},
    "corner_sofa": {"wood": 6, "nails": 6, "screws": 5, "fabric": 8},
    "queen_bed": {"wood": 6, "nails": 5, "screws": 5, "fabric": 5},
    "bunk_bed": {"wood": 8, "nails": 8, "screws": 6, "fabric": 4},
    "beanbag": {"fabric": 5},
    "footstool": {"wood": 1, "nails": 1, "fabric": 1},
    "blahaj": {"fabric": 4},
    "long_rug": {"fabric": 4},
    "microwave": {"nails": 1, "screws": 4},
    "toaster": {"nails": 1, "screws": 2},
    "table_lamp": {"screws": 1, "fabric": 1},
    "lantern": {"nails": 1, "screws": 1},
    "worklight": {"screws": 3, "nails": 1},
    "tv": {"screws": 4, "nails": 1},
    "box_tv": {"wood": 2, "screws": 3, "nails": 1},
    "bookshelf": {"wood": 6, "nails": 8, "screws": 5},
    "small_bookshelf": {"wood": 3, "nails": 4, "screws": 3},
    "door": {"wood": 4, "nails": 3, "screws": 3},
    "ladder": {"wood": 3, "nails": 6},
    "stepladder": {"wood": 2, "nails": 4, "screws": 2},
    "mirror": {"wood": 1, "nails": 2, "screws": 2},
    "wooden_fence": {"wood": 3, "nails": 4},
    "heavy_box": {"wood": 8, "nails": 10},
    "mannequin": {"wood": 2, "screws": 3, "fabric": 2},
    "tall_plant": {"wood": 1, "fabric": 2},
    "small_plant": {"wood": 1, "fabric": 1},
    "small_tree": {"wood": 2, "fabric": 3},
}
# Materials gained by dismantling furniture.
const YIELD := {
    "shelf": {"wood": 3, "nails": 4, "screws": 3},
    "table": {"wood": 2, "nails": 3, "screws": 2},
    "glass_table": {"glass": 2, "screws": 2, "nails": 1},
    "chair": {"wood": 1, "nails": 2, "screws": 2},
    "pallet": {"wood": 2, "nails": 4},
    "bed": {"wood": 3, "nails": 3, "screws": 3, "fabric": 2},
    "lamp": {"screws": 2, "fabric": 1},
    "sofa": {"wood": 3, "nails": 3, "screws": 2, "fabric": 4},
    "armchair": {"wood": 2, "nails": 2, "screws": 2, "fabric": 2},
    "coffee_table": {"wood": 2, "nails": 2, "screws": 2},
    "tv_stand": {"wood": 3, "nails": 3, "screws": 3},
    "rug": {"fabric": 3},
    "nightstand": {"wood": 1, "nails": 2, "screws": 1},
    "wardrobe": {"wood": 5, "nails": 4, "screws": 4},
    "bench": {"wood": 3, "nails": 4, "screws": 2},
    "lawn_chair": {"wood": 1, "nails": 1, "screws": 2, "fabric": 1},
    "parasol_table": {"wood": 2, "nails": 2, "screws": 2, "fabric": 2},
    "grill": {"nails": 1, "screws": 3},
    "planter": {"wood": 1, "nails": 1},
    "flower_bed": {"wood": 3, "nails": 3},
    "birdbath": {"wood": 1, "nails": 1, "screws": 1},
    "counter": {"wood": 3, "nails": 3, "screws": 3},
    "fridge": {"nails": 1, "screws": 4},
    "stove": {"nails": 1, "screws": 4},
    "bathtub": {"wood": 1, "nails": 2, "screws": 3},
    "toilet": {"nails": 1, "screws": 2},
    "sink": {"wood": 1, "nails": 1, "screws": 2},
    "toy_box": {"wood": 2, "nails": 3},
    "kids_table": {"wood": 1, "nails": 2, "screws": 1},
    "kids_chair": {"wood": 1, "nails": 1, "screws": 1},
    "blocks": {"wood": 1, "nails": 1},
    "playmat": {"fabric": 2},
    "cafe_table": {"wood": 2, "nails": 3, "screws": 2},
    "cafe_chair": {"wood": 1, "nails": 2, "screws": 1},
    "pot": {"wood": 1},
    "small_planter": {"wood": 1, "nails": 1},
    "stool": {"wood": 1, "nails": 1},
    "bar_stool": {"wood": 1, "screws": 1},
    "office_chair": {"screws": 3, "fabric": 1},
    "bar_chair": {"wood": 1, "nails": 1, "screws": 2},
    "office_desk": {"wood": 3, "nails": 3, "screws": 3},
    "picnic_table": {"wood": 4, "nails": 5, "screws": 3},
    "bar_table": {"wood": 1, "nails": 1, "screws": 2},
    "small_bench": {"wood": 1, "nails": 2, "screws": 1},
    "short_couch": {"wood": 2, "nails": 2, "screws": 2, "fabric": 3},
    "corner_sofa": {"wood": 4, "nails": 4, "screws": 3, "fabric": 6},
    "queen_bed": {"wood": 4, "nails": 4, "screws": 4, "fabric": 3},
    "bunk_bed": {"wood": 6, "nails": 6, "screws": 5, "fabric": 3},
    "beanbag": {"fabric": 4},
    "footstool": {"wood": 1, "fabric": 1},
    "blahaj": {"fabric": 3},
    "long_rug": {"fabric": 3},
    "microwave": {"screws": 3},
    "toaster": {"screws": 2},
    "table_lamp": {"screws": 1, "fabric": 1},
    "lantern": {"screws": 1},
    "worklight": {"screws": 2},
    "tv": {"screws": 3},
    "box_tv": {"wood": 1, "screws": 2},
    "bookshelf": {"wood": 4, "nails": 6, "screws": 4},
    "small_bookshelf": {"wood": 2, "nails": 3, "screws": 2},
    "door": {"wood": 3, "nails": 2, "screws": 2},
    "ladder": {"wood": 2, "nails": 4},
    "stepladder": {"wood": 1, "nails": 3, "screws": 1},
    "mirror": {"wood": 1, "screws": 1, "glass": 2},
    "wooden_fence": {"wood": 2, "nails": 3},
    "heavy_box": {"wood": 6, "nails": 8},
    "mannequin": {"wood": 1, "screws": 2, "fabric": 1},
    "tall_plant": {"wood": 1, "fabric": 1},
    "small_plant": {"fabric": 1},
    "small_tree": {"wood": 1, "fabric": 2},
}
# Furniture models: [size, offset from center, color]. Swap for .glb later.
# Every model faces +Z (backrest / back panel on the -Z side).
const PARTS := {
    "shelf": [
        [Vector3(1.5, 2.0, 0.04), Vector3(0, 0, -0.23), WOOD],
        [Vector3(0.04, 2.0, 0.5), Vector3(-0.73, 0, 0), WOOD],
        [Vector3(0.04, 2.0, 0.5), Vector3(0.73, 0, 0), WOOD],
        [Vector3(1.5, 0.04, 0.5), Vector3(0, -0.98, 0), WOOD],
        [Vector3(1.5, 0.04, 0.5), Vector3(0, -0.5, 0), WOOD],
        [Vector3(1.5, 0.04, 0.5), Vector3(0, 0.0, 0), WOOD],
        [Vector3(1.5, 0.04, 0.5), Vector3(0, 0.5, 0), WOOD],
        [Vector3(1.5, 0.04, 0.5), Vector3(0, 0.98, 0), WOOD],
    ],
    "table": [
        [Vector3(1.6, 0.06, 0.9), Vector3(0, 0.37, 0), WOOD],
        [Vector3(0.06, 0.74, 0.06), Vector3(-0.72, 0, -0.38), DARK],
        [Vector3(0.06, 0.74, 0.06), Vector3(0.72, 0, -0.38), DARK],
        [Vector3(0.06, 0.74, 0.06), Vector3(-0.72, 0, 0.38), DARK],
        [Vector3(0.06, 0.74, 0.06), Vector3(0.72, 0, 0.38), DARK],
    ],
    "glass_table": [
        [Vector3(1.6, 0.04, 0.9), Vector3(0, 0.38, 0), Color(0.7, 0.88, 1.0, 0.3)],
        [Vector3(0.05, 0.74, 0.05), Vector3(-0.74, 0, -0.39), METAL],
        [Vector3(0.05, 0.74, 0.05), Vector3(0.74, 0, -0.39), METAL],
        [Vector3(0.05, 0.74, 0.05), Vector3(-0.74, 0, 0.39), METAL],
        [Vector3(0.05, 0.74, 0.05), Vector3(0.74, 0, 0.39), METAL],
        [Vector3(1.5, 0.03, 0.04), Vector3(0, 0.33, -0.39), METAL],
        [Vector3(1.5, 0.03, 0.04), Vector3(0, 0.33, 0.39), METAL],
    ],
    "chair": [
        [Vector3(0.5, 0.05, 0.5), Vector3(0, 0, 0), WOOD],
        [Vector3(0.5, 0.45, 0.05), Vector3(0, 0.225, -0.225), WOOD],
        [Vector3(0.05, 0.45, 0.05), Vector3(-0.2, -0.225, -0.2), DARK],
        [Vector3(0.05, 0.45, 0.05), Vector3(0.2, -0.225, -0.2), DARK],
        [Vector3(0.05, 0.45, 0.05), Vector3(-0.2, -0.225, 0.2), DARK],
        [Vector3(0.05, 0.45, 0.05), Vector3(0.2, -0.225, 0.2), DARK],
    ],
    "pallet": [
        [Vector3(1.2, 0.03, 0.2), Vector3(0, 0.06, -0.35), WOOD],
        [Vector3(1.2, 0.03, 0.2), Vector3(0, 0.06, 0), WOOD],
        [Vector3(1.2, 0.03, 0.2), Vector3(0, 0.06, 0.35), WOOD],
        [Vector3(0.2, 0.08, 1.0), Vector3(-0.5, -0.035, 0), DARK],
        [Vector3(0.2, 0.08, 1.0), Vector3(0, -0.035, 0), DARK],
        [Vector3(0.2, 0.08, 1.0), Vector3(0.5, -0.035, 0), DARK],
    ],
    "bed": [
        [Vector3(1.0, 0.25, 2.0), Vector3(0, -0.125, 0), DARK],
        [Vector3(0.94, 0.15, 1.9), Vector3(0, 0.075, 0), Color(0.8, 0.84, 0.92)],
        [Vector3(0.5, 0.1, 0.3), Vector3(0, 0.2, -0.8), Color(1, 1, 1)],
        [Vector3(1.0, 0.5, 0.06), Vector3(0, 0, -0.97), DARK],
    ],
    "lamp": [
        [Vector3(0.3, 0.04, 0.3), Vector3(0, -0.78, 0), Color(0.2, 0.2, 0.2)],
        [Vector3(0.04, 1.4, 0.04), Vector3(0, -0.06, 0), Color(0.2, 0.2, 0.2)],
    ],
    # --- living room ---
    "sofa": [
        [Vector3(2.0, 0.4, 0.9), Vector3(0, -0.25, 0), SOFA_C],
        [Vector3(2.0, 0.5, 0.25), Vector3(0, 0.2, -0.325), SOFA_D],
        [Vector3(0.2, 0.3, 0.65), Vector3(-0.9, 0.1, 0.125), SOFA_D],
        [Vector3(0.2, 0.3, 0.65), Vector3(0.9, 0.1, 0.125), SOFA_D],
        [Vector3(1.6, 0.12, 0.6), Vector3(0, 0.01, 0.1), SOFA_C],
    ],
    "armchair": [
        [Vector3(0.9, 0.4, 0.9), Vector3(0, -0.25, 0), ARM_C],
        [Vector3(0.9, 0.5, 0.2), Vector3(0, 0.2, -0.35), ARM_D],
        [Vector3(0.15, 0.3, 0.65), Vector3(-0.375, 0.1, 0.125), ARM_D],
        [Vector3(0.15, 0.3, 0.65), Vector3(0.375, 0.1, 0.125), ARM_D],
        [Vector3(0.6, 0.12, 0.6), Vector3(0, 0.01, 0.1), ARM_C],
    ],
    "coffee_table": [
        [Vector3(1.1, 0.05, 0.6), Vector3(0, 0.175, 0), WOOD],
        [Vector3(0.05, 0.35, 0.05), Vector3(-0.5, -0.025, -0.25), DARK],
        [Vector3(0.05, 0.35, 0.05), Vector3(0.5, -0.025, -0.25), DARK],
        [Vector3(0.05, 0.35, 0.05), Vector3(-0.5, -0.025, 0.25), DARK],
        [Vector3(0.05, 0.35, 0.05), Vector3(0.5, -0.025, 0.25), DARK],
    ],
    "tv_stand": [
        [Vector3(1.4, 0.4, 0.45), Vector3(0, -0.35, 0), DARK],
        [Vector3(0.3, 0.1, 0.2), Vector3(0, -0.1, 0), BLACK],
    ],
    "rug": [
        [Vector3(2.4, 0.02, 1.6), Vector3(0, 0, 0), Color(0.55, 0.25, 0.25)],
        [Vector3(2.0, 0.025, 1.2), Vector3(0, 0, 0), Color(0.8, 0.7, 0.5)],
    ],
    # --- bedroom ---
    "nightstand": [
        [Vector3(0.5, 0.5, 0.4), Vector3(0, -0.025, 0), WOOD],
        [Vector3(0.54, 0.05, 0.44), Vector3(0, 0.25, 0), DARK],
        [Vector3(0.1, 0.03, 0.02), Vector3(0, 0.1, 0.21), METAL],
    ],
    "wardrobe": [
        [Vector3(1.2, 2.0, 0.6), Vector3(0, 0, 0), Color(0.5, 0.38, 0.28)],
        [Vector3(0.02, 1.8, 0.02), Vector3(0, 0, 0.31), DARK],
        [Vector3(0.05, 0.12, 0.03), Vector3(-0.1, 0, 0.31), METAL],
        [Vector3(0.05, 0.12, 0.03), Vector3(0.1, 0, 0.31), METAL],
    ],
    # --- lawn ---
    "bench": [
        [Vector3(1.6, 0.06, 0.5), Vector3(0, -0.12, 0.02), WOOD],
        [Vector3(0.08, 0.33, 0.45), Vector3(-0.7, -0.285, 0.02), DARK],
        [Vector3(0.08, 0.33, 0.45), Vector3(0.7, -0.285, 0.02), DARK],
        [Vector3(1.6, 0.35, 0.05), Vector3(0, 0.2, -0.25), WOOD],
        [Vector3(0.06, 0.9, 0.06), Vector3(-0.75, 0, -0.25), DARK],
        [Vector3(0.06, 0.9, 0.06), Vector3(0.75, 0, -0.25), DARK],
    ],
    "lawn_chair": [
        [Vector3(0.6, 0.06, 0.6), Vector3(0, -0.15, 0), Color(0.3, 0.6, 0.7)],
        [Vector3(0.6, 0.5, 0.05), Vector3(0, 0.13, -0.3), Color(0.3, 0.6, 0.7)],
        [Vector3(0.05, 0.28, 0.05), Vector3(-0.27, -0.26, -0.27), METAL],
        [Vector3(0.05, 0.28, 0.05), Vector3(0.27, -0.26, -0.27), METAL],
        [Vector3(0.05, 0.28, 0.05), Vector3(-0.27, -0.26, 0.27), METAL],
        [Vector3(0.05, 0.28, 0.05), Vector3(0.27, -0.26, 0.27), METAL],
        [Vector3(0.05, 0.04, 0.5), Vector3(-0.33, 0.02, 0), METAL],
        [Vector3(0.05, 0.04, 0.5), Vector3(0.33, 0.02, 0), METAL],
    ],
    "parasol_table": [
        [Vector3(0.06, 2.4, 0.06), Vector3(0, 0, 0), METAL],
        [Vector3(1.0, 0.05, 1.0), Vector3(0, -0.45, 0), WOOD],
        [Vector3(0.06, 0.72, 0.06), Vector3(-0.42, -0.84, -0.42), DARK],
        [Vector3(0.06, 0.72, 0.06), Vector3(0.42, -0.84, -0.42), DARK],
        [Vector3(0.06, 0.72, 0.06), Vector3(-0.42, -0.84, 0.42), DARK],
        [Vector3(0.06, 0.72, 0.06), Vector3(0.42, -0.84, 0.42), DARK],
        [Vector3(2.0, 0.12, 2.0), Vector3(0, 1.1, 0), Color(0.9, 0.35, 0.3)],
    ],
    "grill": [
        [Vector3(0.05, 0.5, 0.05), Vector3(-0.32, -0.25, -0.18), METAL],
        [Vector3(0.05, 0.5, 0.05), Vector3(0.32, -0.25, -0.18), METAL],
        [Vector3(0.05, 0.5, 0.05), Vector3(-0.32, -0.25, 0.18), METAL],
        [Vector3(0.05, 0.5, 0.05), Vector3(0.32, -0.25, 0.18), METAL],
        [Vector3(0.8, 0.3, 0.5), Vector3(0, 0.15, 0), BLACK],
        [Vector3(0.8, 0.2, 0.5), Vector3(0, 0.4, 0), Color(0.5, 0.12, 0.1)],
        [Vector3(0.4, 0.04, 0.04), Vector3(0, 0.45, 0.27), METAL],
    ],
    # --- garden ---
    "planter": [
        [Vector3(0.46, 0.4, 0.46), Vector3(0, -0.05, 0), TERRA],
        [Vector3(0.6, 0.1, 0.6), Vector3(0, 0.2, 0), Color(0.78, 0.45, 0.3)],
        [Vector3(0.5, 0.02, 0.5), Vector3(0, 0.25, 0), SOIL],
    ],
    "flower_bed": [
        [Vector3(2.0, 0.3, 0.8), Vector3(0, -0.1, 0), DARK],
        [Vector3(1.84, 0.02, 0.64), Vector3(0, 0.06, 0), SOIL],
        [Vector3(0.14, 0.2, 0.14), Vector3(-0.7, 0.15, -0.2), RED],
        [Vector3(0.14, 0.2, 0.14), Vector3(-0.3, 0.15, 0.15), YELLOW],
        [Vector3(0.14, 0.2, 0.14), Vector3(0.1, 0.15, -0.15), PINK],
        [Vector3(0.14, 0.2, 0.14), Vector3(0.5, 0.15, 0.2), WHITE],
        [Vector3(0.14, 0.2, 0.14), Vector3(0.8, 0.15, -0.1), RED],
    ],
    "birdbath": [
        [Vector3(0.45, 0.1, 0.45), Vector3(0, -0.35, 0), STONE],
        [Vector3(0.2, 0.5, 0.2), Vector3(0, -0.05, 0), STONE],
        [Vector3(0.6, 0.12, 0.6), Vector3(0, 0.26, 0), STONE],
        [Vector3(0.5, 0.02, 0.5), Vector3(0, 0.33, 0), Color(0.45, 0.7, 0.9)],
    ],
    # --- kitchen ---
    "counter": [
        [Vector3(1.2, 0.85, 0.65), Vector3(0, -0.05, 0), WHITE],
        [Vector3(1.24, 0.1, 0.69), Vector3(0, 0.425, 0), Color(0.25, 0.25, 0.28)],
        [Vector3(0.2, 0.03, 0.02), Vector3(-0.3, 0.2, 0.34), METAL],
        [Vector3(0.2, 0.03, 0.02), Vector3(0.3, 0.2, 0.34), METAL],
    ],
    "fridge": [
        [Vector3(0.8, 1.8, 0.04), Vector3(0, 0, -0.355), FRIDGE_C],
        [Vector3(0.04, 1.8, 0.75), Vector3(-0.38, 0, 0), FRIDGE_C],
        [Vector3(0.04, 1.8, 0.75), Vector3(0.38, 0, 0), FRIDGE_C],
        [Vector3(0.8, 0.04, 0.75), Vector3(0, 0.88, 0), FRIDGE_C],
        [Vector3(0.8, 0.04, 0.75), Vector3(0, -0.88, 0), FRIDGE_C],
        [Vector3(0.72, 1.72, 0.01), Vector3(0, 0, -0.33), FRIDGE_IN],
        [Vector3(0.72, 0.02, 0.66), Vector3(0, 0.55, 0.01), FRIDGE_IN],
        [Vector3(0.72, 0.02, 0.66), Vector3(0, 0.2, 0.01), FRIDGE_IN],
        [Vector3(0.72, 0.02, 0.66), Vector3(0, -0.15, 0.01), FRIDGE_IN],
        [Vector3(0.72, 0.02, 0.66), Vector3(0, -0.5, 0.01), FRIDGE_IN],
    ],
    # Origin = centre of the door; make_piece hangs it on a hinge at the fridge's left edge.
    "fridge_door": [
        [Vector3(0.76, 1.76, 0.04), Vector3(0, 0, 0), FRIDGE_C],
        [Vector3(0.74, 0.02, 0.01), Vector3(0, 0.35, 0.025), GREY],
        [Vector3(0.04, 0.5, 0.04), Vector3(0.3, 0.6, 0.04), METAL],
        [Vector3(0.04, 0.35, 0.04), Vector3(0.3, -0.1, 0.04), METAL],
    ],
    "stove": [
        [Vector3(0.8, 0.9, 0.65), Vector3(0, -0.025, 0), WHITE],
        [Vector3(0.8, 0.05, 0.65), Vector3(0, 0.45, 0), Color(0.2, 0.2, 0.22)],
        [Vector3(0.18, 0.01, 0.18), Vector3(-0.2, 0.48, -0.15), BLACK],
        [Vector3(0.18, 0.01, 0.18), Vector3(0.2, 0.48, -0.15), BLACK],
        [Vector3(0.18, 0.01, 0.18), Vector3(-0.2, 0.48, 0.15), BLACK],
        [Vector3(0.18, 0.01, 0.18), Vector3(0.2, 0.48, 0.15), BLACK],
        [Vector3(0.5, 0.3, 0.02), Vector3(0, 0.0, 0.33), BLACK],
    ],
    # --- bathroom ---
    "bathtub": [
        [Vector3(1.7, 0.6, 0.8), Vector3(0, 0, 0), WHITE],
        [Vector3(1.5, 0.02, 0.6), Vector3(0, 0.3, 0), Color(0.7, 0.85, 0.9)],
        [Vector3(0.08, 0.15, 0.08), Vector3(0.7, 0.375, -0.3), METAL],
    ],
    "toilet": [
        [Vector3(0.4, 0.4, 0.5), Vector3(0, -0.2, 0.1), WHITE],
        [Vector3(0.38, 0.04, 0.5), Vector3(0, 0.02, 0.1), Color(0.85, 0.85, 0.82)],
        [Vector3(0.42, 0.5, 0.2), Vector3(0, 0.15, -0.25), WHITE],
    ],
    "sink": [
        [Vector3(0.7, 0.75, 0.5), Vector3(0, -0.075, 0), Color(0.85, 0.85, 0.8)],
        [Vector3(0.74, 0.06, 0.54), Vector3(0, 0.33, 0), WHITE],
        [Vector3(0.4, 0.03, 0.3), Vector3(0, 0.375, 0.03), Color(0.7, 0.85, 0.9)],
        [Vector3(0.04, 0.18, 0.04), Vector3(0, 0.45, -0.15), METAL],
    ],
    # --- playroom ---
    "toy_box": [
        [Vector3(0.9, 0.5, 0.5), Vector3(0, -0.025, 0), Color(0.9, 0.5, 0.2)],
        [Vector3(0.92, 0.06, 0.52), Vector3(0, 0.245, 0), BLUE],
        [Vector3(0.15, 0.15, 0.15), Vector3(0.2, 0.3, 0), RED],
    ],
    "kids_table": [
        [Vector3(0.9, 0.05, 0.9), Vector3(0, 0.225, 0), YELLOW],
        [Vector3(0.06, 0.45, 0.06), Vector3(-0.4, -0.025, -0.4), BLUE],
        [Vector3(0.06, 0.45, 0.06), Vector3(0.4, -0.025, -0.4), BLUE],
        [Vector3(0.06, 0.45, 0.06), Vector3(-0.4, -0.025, 0.4), BLUE],
        [Vector3(0.06, 0.45, 0.06), Vector3(0.4, -0.025, 0.4), BLUE],
    ],
    "kids_chair": [
        [Vector3(0.35, 0.04, 0.35), Vector3(0, -0.03, 0), RED],
        [Vector3(0.35, 0.25, 0.04), Vector3(0, 0.125, -0.155), RED],
        [Vector3(0.04, 0.22, 0.04), Vector3(-0.14, -0.14, -0.14), DARK],
        [Vector3(0.04, 0.22, 0.04), Vector3(0.14, -0.14, -0.14), DARK],
        [Vector3(0.04, 0.22, 0.04), Vector3(-0.14, -0.14, 0.14), DARK],
        [Vector3(0.04, 0.22, 0.04), Vector3(0.14, -0.14, 0.14), DARK],
    ],
    "blocks": [
        [Vector3(0.2, 0.2, 0.2), Vector3(-0.2, -0.2, 0), RED],
        [Vector3(0.2, 0.2, 0.2), Vector3(0.0, -0.2, 0), BLUE],
        [Vector3(0.2, 0.2, 0.2), Vector3(0.2, -0.2, 0), YELLOW],
        [Vector3(0.2, 0.2, 0.2), Vector3(-0.1, 0.0, 0), GREEN],
        [Vector3(0.2, 0.2, 0.2), Vector3(0.1, 0.0, 0), RED],
        [Vector3(0.2, 0.2, 0.2), Vector3(0.0, 0.2, 0), PINK],
        [Vector3(0.2, 0.2, 0.2), Vector3(0.25, -0.2, 0.25), BLUE],
        [Vector3(0.2, 0.2, 0.2), Vector3(-0.25, -0.2, 0.22), GREEN],
    ],
    "playmat": [
        [Vector3(2.0, 0.02, 2.0), Vector3(0, 0, 0), BLUE],
        [Vector3(1.0, 0.025, 1.0), Vector3(0, 0, 0), YELLOW],
        [Vector3(0.5, 0.03, 0.5), Vector3(-0.65, 0, -0.65), GREEN],
        [Vector3(0.5, 0.03, 0.5), Vector3(0.65, 0, 0.65), RED],
    ],
    # --- cafeteria ---
    "cafe_table": [
        [Vector3(2.4, 0.05, 0.8), Vector3(0, 0.375, 0), WHITE],
        [Vector3(0.06, 0.75, 0.06), Vector3(-1.1, -0.025, -0.33), GREY],
        [Vector3(0.06, 0.75, 0.06), Vector3(1.1, -0.025, -0.33), GREY],
        [Vector3(0.06, 0.75, 0.06), Vector3(-1.1, -0.025, 0.33), GREY],
        [Vector3(0.06, 0.75, 0.06), Vector3(1.1, -0.025, 0.33), GREY],
    ],
    "cafe_chair": [
        [Vector3(0.45, 0.05, 0.45), Vector3(0, -0.05, 0), WHITE],
        [Vector3(0.45, 0.4, 0.05), Vector3(0, 0.175, -0.2), WHITE],
        [Vector3(0.04, 0.4, 0.04), Vector3(-0.18, -0.225, -0.18), GREY],
        [Vector3(0.04, 0.4, 0.04), Vector3(0.18, -0.225, -0.18), GREY],
        [Vector3(0.04, 0.4, 0.04), Vector3(-0.18, -0.225, 0.18), GREY],
        [Vector3(0.04, 0.4, 0.04), Vector3(0.18, -0.225, 0.18), GREY],
    ],
    # --- more furniture (wiki list) ---
    "pot": [
        [Vector3(0.26, 0.2, 0.26), Vector3(0, -0.1, 0), TERRA],
        [Vector3(0.38, 0.2, 0.38), Vector3(0, 0.1, 0), Color(0.78, 0.45, 0.3)],
        [Vector3(0.32, 0.02, 0.32), Vector3(0, 0.2, 0), SOIL],
    ],
    "small_planter": [
        [Vector3(0.9, 0.28, 0.32), Vector3(0, -0.01, 0), DARK],
        [Vector3(0.94, 0.04, 0.36), Vector3(0, 0.13, 0), WOOD],
        [Vector3(0.84, 0.02, 0.24), Vector3(0, 0.15, 0), SOIL],
    ],
    "stool": [
        [Vector3(0.4, 0.05, 0.4), Vector3(0, 0.275, 0), WOOD],
        [Vector3(0.04, 0.55, 0.04), Vector3(-0.16, -0.025, -0.16), DARK],
        [Vector3(0.04, 0.55, 0.04), Vector3(-0.16, -0.025, 0.16), DARK],
        [Vector3(0.04, 0.55, 0.04), Vector3(0.16, -0.025, -0.16), DARK],
        [Vector3(0.04, 0.55, 0.04), Vector3(0.16, -0.025, 0.16), DARK],
    ],
    "bar_stool": [
        [Vector3(0.38, 0.05, 0.38), Vector3(0, 0.4, 0), RED],
        [Vector3(0.04, 0.8, 0.04), Vector3(-0.15, -0.025, -0.15), METAL],
        [Vector3(0.04, 0.8, 0.04), Vector3(-0.15, -0.025, 0.15), METAL],
        [Vector3(0.04, 0.8, 0.04), Vector3(0.15, -0.025, -0.15), METAL],
        [Vector3(0.04, 0.8, 0.04), Vector3(0.15, -0.025, 0.15), METAL],
        [Vector3(0.3, 0.03, 0.04), Vector3(0, -0.15, 0.15), METAL],
        [Vector3(0.3, 0.03, 0.04), Vector3(0, -0.15, -0.15), METAL],
    ],
    "office_chair": [
        [Vector3(0.55, 0.04, 0.08), Vector3(0, -0.48, 0), BLACK],
        [Vector3(0.08, 0.04, 0.55), Vector3(0, -0.48, 0), BLACK],
        [Vector3(0.05, 0.35, 0.05), Vector3(0, -0.3, 0), METAL],
        [Vector3(0.5, 0.1, 0.5), Vector3(0, -0.08, 0), Color(0.2, 0.22, 0.3)],
        [Vector3(0.5, 0.5, 0.08), Vector3(0, 0.22, -0.22), Color(0.2, 0.22, 0.3)],
        [Vector3(0.05, 0.2, 0.3), Vector3(-0.27, 0.05, 0), BLACK],
        [Vector3(0.05, 0.2, 0.3), Vector3(0.27, 0.05, 0), BLACK],
    ],
    "bar_chair": [
        [Vector3(0.42, 0.05, 0.42), Vector3(0, -0.02, 0), BLUE],
        [Vector3(0.42, 0.4, 0.04), Vector3(0, 0.25, -0.19), BLUE],
        [Vector3(0.04, 0.48, 0.04), Vector3(-0.18, -0.26, -0.18), METAL],
        [Vector3(0.04, 0.48, 0.04), Vector3(-0.18, -0.26, 0.18), METAL],
        [Vector3(0.04, 0.48, 0.04), Vector3(0.18, -0.26, -0.18), METAL],
        [Vector3(0.04, 0.48, 0.04), Vector3(0.18, -0.26, 0.18), METAL],
        [Vector3(0.04, 0.5, 0.04), Vector3(-0.18, 0.25, -0.19), METAL],
        [Vector3(0.04, 0.5, 0.04), Vector3(0.18, 0.25, -0.19), METAL],
    ],
    "office_desk": [
        [Vector3(1.6, 0.05, 0.8), Vector3(0, 0.35, 0), WOOD],
        [Vector3(0.04, 0.7, 0.76), Vector3(-0.78, -0.025, 0), DARK],
        [Vector3(0.45, 0.7, 0.76), Vector3(0.55, -0.025, 0), DARK],
        [Vector3(1.1, 0.3, 0.03), Vector3(-0.2, 0.15, -0.36), DARK],
        [Vector3(0.4, 0.18, 0.01), Vector3(0.55, 0.2, 0.385), WOOD],
        [Vector3(0.4, 0.18, 0.01), Vector3(0.55, -0.02, 0.385), WOOD],
        [Vector3(0.4, 0.18, 0.01), Vector3(0.55, -0.24, 0.385), WOOD],
        [Vector3(0.1, 0.02, 0.02), Vector3(0.55, 0.2, 0.4), METAL],
        [Vector3(0.1, 0.02, 0.02), Vector3(0.55, -0.02, 0.4), METAL],
        [Vector3(0.1, 0.02, 0.02), Vector3(0.55, -0.24, 0.4), METAL],
    ],
    "picnic_table": [
        [Vector3(1.8, 0.06, 0.8), Vector3(0, 0.37, 0), WOOD],
        [Vector3(1.8, 0.05, 0.35), Vector3(0, 0.03, 0.58), WOOD],
        [Vector3(1.8, 0.05, 0.35), Vector3(0, 0.03, -0.58), WOOD],
        [Vector3(0.07, 0.78, 0.07), Vector3(-0.7, 0, -0.3), DARK],
        [Vector3(0.07, 0.78, 0.07), Vector3(-0.7, 0, 0.3), DARK],
        [Vector3(0.07, 0.78, 0.07), Vector3(0.7, 0, -0.3), DARK],
        [Vector3(0.07, 0.78, 0.07), Vector3(0.7, 0, 0.3), DARK],
        [Vector3(0.07, 0.07, 1.4), Vector3(-0.7, -0.03, 0), DARK],
        [Vector3(0.07, 0.07, 1.4), Vector3(0.7, -0.03, 0), DARK],
        [Vector3(0.07, 0.35, 0.07), Vector3(-0.7, -0.2, 0.62), DARK],
        [Vector3(0.07, 0.35, 0.07), Vector3(0.7, -0.2, 0.62), DARK],
        [Vector3(0.07, 0.35, 0.07), Vector3(-0.7, -0.2, -0.62), DARK],
        [Vector3(0.07, 0.35, 0.07), Vector3(0.7, -0.2, -0.62), DARK],
    ],
    "bar_table": [
        [Vector3(0.8, 0.05, 0.8), Vector3(0, 0.5, 0), DARK, "cyl"],
        [Vector3(0.08, 1, 0.08), Vector3(0, -0.025, 0), METAL, "cyl"],
        [Vector3(0.5, 0.04, 0.5), Vector3(0, -0.505, 0), METAL, "cyl"],
    ],
    "small_bench": [
        [Vector3(0.9, 0.05, 0.4), Vector3(0, 0.175, 0), WOOD],
        [Vector3(0.06, 0.4, 0.36), Vector3(-0.38, -0.05, 0), DARK],
        [Vector3(0.06, 0.4, 0.36), Vector3(0.38, -0.05, 0), DARK],
    ],
    "short_couch": [
        [Vector3(1.5, 0.4, 0.9), Vector3(0, -0.25, 0), Color(0.8, 0.78, 0.72)],
        [Vector3(1.5, 0.5, 0.25), Vector3(0, 0.2, -0.325), Color(0.68, 0.66, 0.6)],
        [Vector3(0.2, 0.3, 0.65), Vector3(-0.65, 0.1, 0.125), Color(0.68, 0.66, 0.6)],
        [Vector3(0.2, 0.3, 0.65), Vector3(0.65, 0.1, 0.125), Color(0.68, 0.66, 0.6)],
        [Vector3(1.1, 0.12, 0.6), Vector3(0, 0.01, 0.1), Color(0.8, 0.78, 0.72)],
    ],
    "corner_sofa": [
        [Vector3(2.4, 0.4, 0.9), Vector3(0, -0.25, -0.75), Color(0.4, 0.4, 0.46)],
        [Vector3(0.9, 0.4, 1.5), Vector3(-0.75, -0.25, 0.45), Color(0.4, 0.4, 0.46)],
        [Vector3(2.4, 0.5, 0.25), Vector3(0, 0.2, -1.075), Color(0.3, 0.3, 0.36)],
        [Vector3(0.25, 0.5, 1.5), Vector3(-1.075, 0.2, 0.45), Color(0.3, 0.3, 0.36)],
        [Vector3(0.2, 0.3, 0.65), Vector3(1.1, 0.1, -0.625), Color(0.3, 0.3, 0.36)],
        [Vector3(0.65, 0.3, 0.2), Vector3(-0.625, 0.1, 1.1), Color(0.3, 0.3, 0.36)],
        [Vector3(1.9, 0.12, 0.6), Vector3(0.05, 0.01, -0.7), Color(0.4, 0.4, 0.46)],
        [Vector3(0.6, 0.12, 1), Vector3(-0.65, 0.01, 0.55), Color(0.4, 0.4, 0.46)],
    ],
    "queen_bed": [
        [Vector3(1.6, 0.25, 2.1), Vector3(0, -0.15, 0), DARK],
        [Vector3(1.5, 0.18, 2), Vector3(0, 0.065, 0), Color(0.5, 0.6, 0.85)],
        [Vector3(1.5, 0.02, 1.1), Vector3(0, 0.165, 0.4), Color(0.35, 0.45, 0.75)],
        [Vector3(0.55, 0.1, 0.3), Vector3(-0.4, 0.2, -0.8), WHITE],
        [Vector3(0.55, 0.1, 0.3), Vector3(0.4, 0.2, -0.8), WHITE],
        [Vector3(1.6, 0.55, 0.06), Vector3(0, 0, -1.02), DARK],
    ],
    "bunk_bed": [
        [Vector3(0.08, 1.8, 0.08), Vector3(-0.46, 0, -0.96), DARK],
        [Vector3(0.08, 1.8, 0.08), Vector3(-0.46, 0, 0.96), DARK],
        [Vector3(0.08, 1.8, 0.08), Vector3(0.46, 0, -0.96), DARK],
        [Vector3(0.08, 1.8, 0.08), Vector3(0.46, 0, 0.96), DARK],
        [Vector3(0.94, 0.12, 1.9), Vector3(0, -0.5, 0), DARK],
        [Vector3(0.9, 0.12, 1.85), Vector3(0, -0.38, 0), Color(0.5, 0.6, 0.85)],
        [Vector3(0.4, 0.08, 0.28), Vector3(0, -0.3, -0.75), WHITE],
        [Vector3(0.94, 0.12, 1.9), Vector3(0, 0.3, 0), DARK],
        [Vector3(0.9, 0.12, 1.85), Vector3(0, 0.42, 0), Color(0.5, 0.6, 0.85)],
        [Vector3(0.4, 0.08, 0.28), Vector3(0, 0.5, -0.75), WHITE],
        [Vector3(0.03, 0.25, 1.4), Vector3(-0.47, 0.55, 0.1), DARK],
        [Vector3(0.04, 0.9, 0.04), Vector3(0.2, -0.1, 0.98), WOOD],
        [Vector3(0.04, 0.9, 0.04), Vector3(0.4, -0.1, 0.98), WOOD],
        [Vector3(0.24, 0.03, 0.03), Vector3(0.3, -0.45, 0.98), WOOD],
        [Vector3(0.24, 0.03, 0.03), Vector3(0.3, -0.2, 0.98), WOOD],
        [Vector3(0.24, 0.03, 0.03), Vector3(0.3, 0.05, 0.98), WOOD],
        [Vector3(0.24, 0.03, 0.03), Vector3(0.3, 0.3, 0.98), WOOD],
    ],
    "beanbag": [
        [Vector3(0.85, 0.4, 0.85), Vector3(0, -0.1, 0), Color(0.85, 0.4, 0.35)],
        [Vector3(0.65, 0.2, 0.65), Vector3(0, 0.2, 0.05), Color(0.92, 0.5, 0.42)],
    ],
    "footstool": [
        [Vector3(0.5, 0.15, 0.5), Vector3(0, 0.1, 0), ARM_C],
        [Vector3(0.46, 0.1, 0.46), Vector3(0, -0.02, 0), DARK],
        [Vector3(0.05, 0.12, 0.05), Vector3(-0.2, -0.115, -0.2), DARK],
        [Vector3(0.05, 0.12, 0.05), Vector3(-0.2, -0.115, 0.2), DARK],
        [Vector3(0.05, 0.12, 0.05), Vector3(0.2, -0.115, -0.2), DARK],
        [Vector3(0.05, 0.12, 0.05), Vector3(0.2, -0.115, 0.2), DARK],
    ],
    "blahaj": [
        [Vector3(0.3, 0.22, 0.8), Vector3(0, -0.015, 0), Color(0.5, 0.6, 0.7)],
        [Vector3(0.28, 0.08, 0.7), Vector3(0, -0.07, 0), Color(0.9, 0.92, 0.95)],
        [Vector3(0.1, 0.04, 0.2), Vector3(-0.2, -0.04, 0.1), Color(0.45, 0.55, 0.65)],
        [Vector3(0.1, 0.04, 0.2), Vector3(0.2, -0.04, 0.1), Color(0.45, 0.55, 0.65)],
        [Vector3(0.04, 0.12, 0.2), Vector3(0, 0.1, -0.1), Color(0.45, 0.55, 0.65)],
    ],
    "long_rug": [
        [Vector3(3.2, 0.02, 1), Vector3(0, 0, 0), Color(0.3, 0.38, 0.5)],
        [Vector3(2.9, 0.025, 0.7), Vector3(0, 0, 0), Color(0.8, 0.75, 0.6)],
        [Vector3(2.5, 0.03, 0.12), Vector3(0, 0, 0), RED],
    ],
    "microwave": [
        [Vector3(0.5, 0.3, 0.38), Vector3(0, 0, 0), WHITE],
        [Vector3(0.32, 0.2, 0.01), Vector3(-0.06, 0, 0.19), BLACK],
        [Vector3(0.1, 0.22, 0.01), Vector3(0.17, 0, 0.19), GREY],
    ],
    "toaster": [
        [Vector3(0.3, 0.2, 0.2), Vector3(0, 0, 0), Color(0.8, 0.2, 0.2)],
        [Vector3(0.22, 0.01, 0.03), Vector3(0, 0.1, 0.04), BLACK],
        [Vector3(0.22, 0.01, 0.03), Vector3(0, 0.1, -0.04), BLACK],
        [Vector3(0.03, 0.04, 0.03), Vector3(0.16, 0, 0), METAL],
    ],
    "table_lamp": [
        [Vector3(0.16, 0.03, 0.16), Vector3(0, -0.235, 0), METAL],
        [Vector3(0.03, 0.25, 0.03), Vector3(0, -0.1, 0), METAL],
    ],
    "lantern": [
        [Vector3(0.24, 0.04, 0.24), Vector3(0, 0.18, 0), BLACK],
        [Vector3(0.24, 0.04, 0.24), Vector3(0, -0.18, 0), BLACK],
        [Vector3(0.02, 0.32, 0.02), Vector3(-0.1, 0, -0.1), BLACK],
        [Vector3(0.02, 0.32, 0.02), Vector3(-0.1, 0, 0.1), BLACK],
        [Vector3(0.02, 0.32, 0.02), Vector3(0.1, 0, -0.1), BLACK],
        [Vector3(0.02, 0.32, 0.02), Vector3(0.1, 0, 0.1), BLACK],
    ],
    "worklight": [
        [Vector3(0.03, 0.7, 0.03), Vector3(-0.2, -0.1, -0.2), METAL],
        [Vector3(0.03, 0.7, 0.03), Vector3(0.2, -0.1, -0.2), METAL],
        [Vector3(0.03, 0.7, 0.03), Vector3(-0.2, -0.1, 0.2), METAL],
        [Vector3(0.03, 0.7, 0.03), Vector3(0.2, -0.1, 0.2), METAL],
        [Vector3(0.05, 0.3, 0.05), Vector3(0, 0.1, 0), METAL],
        [Vector3(0.45, 0.3, 0.12), Vector3(0, 0.3, 0), YELLOW],
    ],
    "tv": [
        [Vector3(0.3, 0.04, 0.15), Vector3(0, -0.28, 0), BLACK],
        [Vector3(0.06, 0.1, 0.06), Vector3(0, -0.21, 0), BLACK],
        [Vector3(0.9, 0.5, 0.06), Vector3(0, 0.05, 0), BLACK],
    ],
    "box_tv": [
        [Vector3(0.55, 0.45, 0.4), Vector3(0, 0, -0.06), Color(0.55, 0.5, 0.45)],
        [Vector3(0.55, 0.45, 0.1), Vector3(0, 0, 0.2), Color(0.42, 0.38, 0.34)],
        [Vector3(0.5, 0.04, 0.35), Vector3(0, -0.235, -0.06), BLACK],
    ],
    "bookshelf": [
        [Vector3(1.4, 2.2, 0.03), Vector3(0, 0, -0.185), DARK],
        [Vector3(0.04, 2.2, 0.4), Vector3(-0.68, 0, 0), DARK],
        [Vector3(0.04, 2.2, 0.4), Vector3(0.68, 0, 0), DARK],
        [Vector3(1.4, 0.04, 0.4), Vector3(0, -1.08, 0), WOOD],
        [Vector3(1.4, 0.04, 0.4), Vector3(0, -0.54, 0), WOOD],
        [Vector3(1.4, 0.04, 0.4), Vector3(0, 0, 0), WOOD],
        [Vector3(1.4, 0.04, 0.4), Vector3(0, 0.54, 0), WOOD],
        [Vector3(1.4, 0.04, 0.4), Vector3(0, 1.08, 0), WOOD],
        [Vector3(0.07, 0.4049, 0.22), Vector3(-0.595, -0.8576, 0), WHITE],
        [Vector3(0.09, 0.3035, 0.22), Vector3(-0.505, -0.9083, 0), Color(0.3, 0.6, 0.6)],
        [Vector3(0.09, 0.3939, 0.22), Vector3(-0.405, -0.863, 0), BLUE],
        [Vector3(0.05, 0.2886, 0.22), Vector3(-0.325, -0.9157, 0), RED],
        [Vector3(0.07, 0.4197, 0.22), Vector3(-0.255, -0.8501, 0), YELLOW],
        [Vector3(0.09, 0.2845, 0.22), Vector3(-0.165, -0.9178, 0), RED],
        [Vector3(0.05, 0.3649, 0.22), Vector3(-0.085, -0.8775, 0), WHITE],
        [Vector3(0.09, 0.4014, 0.22), Vector3(-0.005, -0.8593, 0), Color(0.3, 0.6, 0.6)],
        [Vector3(0.07, 0.35, 0.22), Vector3(0.085, -0.885, 0), BLUE],
        [Vector3(0.07, 0.336, 0.22), Vector3(0.165, -0.892, 0), Color(0.3, 0.6, 0.6)],
        [Vector3(0.05, 0.3812, 0.22), Vector3(0.235, -0.8694, 0), Color(0.5, 0.3, 0.6)],
        [Vector3(0.09, 0.3184, 0.22), Vector3(-0.585, -0.3608, 0), BLUE],
        [Vector3(0.05, 0.3351, 0.22), Vector3(-0.505, -0.3525, 0), PINK],
        [Vector3(0.05, 0.4021, 0.22), Vector3(-0.445, -0.319, 0), RED],
        [Vector3(0.05, 0.3455, 0.22), Vector3(-0.385, -0.3473, 0), Color(0.9, 0.55, 0.2)],
        [Vector3(0.09, 0.3694, 0.22), Vector3(-0.305, -0.3353, 0), PINK],
        [Vector3(0.07, 0.3249, 0.22), Vector3(-0.215, -0.3576, 0), Color(0.9, 0.55, 0.2)],
        [Vector3(0.05, 0.2952, 0.22), Vector3(-0.145, -0.3724, 0), BLUE],
        [Vector3(0.07, 0.3946, 0.22), Vector3(0.045, -0.3227, 0), YELLOW],
        [Vector3(0.05, 0.3421, 0.22), Vector3(0.115, -0.3489, 0), GREEN],
        [Vector3(0.05, 0.3379, 0.22), Vector3(0.175, -0.3511, 0), Color(0.9, 0.55, 0.2)],
        [Vector3(0.07, 0.4235, 0.22), Vector3(0.365, -0.3082, 0), RED],
        [Vector3(0.09, 0.3206, 0.22), Vector3(-0.585, 0.1803, 0), RED],
        [Vector3(0.07, 0.4244, 0.22), Vector3(-0.495, 0.2322, 0), BLUE],
        [Vector3(0.05, 0.307, 0.22), Vector3(-0.305, 0.1735, 0), PINK],
        [Vector3(0.09, 0.3243, 0.22), Vector3(-0.105, 0.1822, 0), PINK],
        [Vector3(0.05, 0.2885, 0.22), Vector3(-0.025, 0.1643, 0), GREEN],
        [Vector3(0.07, 0.3308, 0.22), Vector3(0.165, 0.1854, 0), WHITE],
        [Vector3(0.09, 0.3476, 0.22), Vector3(0.255, 0.1938, 0), YELLOW],
        [Vector3(0.05, 0.3691, 0.22), Vector3(0.335, 0.2045, 0), PINK],
        [Vector3(0.09, 0.3124, 0.22), Vector3(0.415, 0.1762, 0), GREEN],
        [Vector3(0.09, 0.4161, 0.22), Vector3(0.515, 0.228, 0), GREEN],
        [Vector3(0.07, 0.4073, 0.22), Vector3(0.605, 0.2237, 0), BLUE],
        [Vector3(0.05, 0.2914, 0.22), Vector3(-0.605, 0.7057, 0), Color(0.3, 0.6, 0.6)],
        [Vector3(0.05, 0.386, 0.22), Vector3(-0.545, 0.753, 0), Color(0.9, 0.55, 0.2)],
        [Vector3(0.09, 0.3486, 0.22), Vector3(-0.465, 0.7343, 0), Color(0.3, 0.6, 0.6)],
        [Vector3(0.09, 0.4216, 0.22), Vector3(-0.365, 0.7708, 0), YELLOW],
        [Vector3(0.09, 0.373, 0.22), Vector3(-0.265, 0.7465, 0), BLUE],
        [Vector3(0.05, 0.3873, 0.22), Vector3(-0.185, 0.7537, 0), BLUE],
        [Vector3(0.07, 0.3124, 0.22), Vector3(-0.115, 0.7162, 0), RED],
        [Vector3(0.07, 0.3547, 0.22), Vector3(-0.035, 0.7373, 0), YELLOW],
        [Vector3(0.05, 0.4086, 0.22), Vector3(0.155, 0.7643, 0), Color(0.5, 0.3, 0.6)],
        [Vector3(0.09, 0.3533, 0.22), Vector3(0.235, 0.7366, 0), YELLOW],
        [Vector3(0.05, 0.3462, 0.22), Vector3(0.315, 0.7331, 0), Color(0.5, 0.3, 0.6)],
    ],
    "small_bookshelf": [
        [Vector3(1, 1.2, 0.03), Vector3(0, 0, -0.16), DARK],
        [Vector3(0.04, 1.2, 0.35), Vector3(-0.48, 0, 0), DARK],
        [Vector3(0.04, 1.2, 0.35), Vector3(0.48, 0, 0), DARK],
        [Vector3(1, 0.04, 0.35), Vector3(0, -0.58, 0), WOOD],
        [Vector3(1, 0.04, 0.35), Vector3(0, -0.2, 0), WOOD],
        [Vector3(1, 0.04, 0.35), Vector3(0, 0.2, 0), WOOD],
        [Vector3(1, 0.04, 0.35), Vector3(0, 0.58, 0), WOOD],
        [Vector3(0.09, 0.2131, 0.1925), Vector3(-0.385, -0.4535, 0), Color(0.5, 0.3, 0.6)],
        [Vector3(0.09, 0.2535, 0.1925), Vector3(-0.285, -0.4332, 0), Color(0.3, 0.6, 0.6)],
        [Vector3(0.07, 0.2661, 0.1925), Vector3(-0.075, -0.4269, 0), GREEN],
        [Vector3(0.05, 0.1985, 0.1925), Vector3(-0.005, -0.4607, 0), WHITE],
        [Vector3(0.07, 0.2425, 0.1925), Vector3(0.065, -0.4388, 0), GREEN],
        [Vector3(0.05, 0.2286, 0.1925), Vector3(0.255, -0.4457, 0), YELLOW],
        [Vector3(0.07, 0.2033, 0.1925), Vector3(0.325, -0.4584, 0), BLUE],
        [Vector3(0.09, 0.2324, 0.1925), Vector3(0.415, -0.4438, 0), YELLOW],
        [Vector3(0.05, 0.2206, 0.1925), Vector3(-0.405, -0.0697, 0), GREEN],
        [Vector3(0.05, 0.2922, 0.1925), Vector3(-0.345, -0.0339, 0), PINK],
        [Vector3(0.05, 0.2562, 0.1925), Vector3(-0.285, -0.0519, 0), GREEN],
        [Vector3(0.09, 0.2193, 0.1925), Vector3(-0.205, -0.0704, 0), Color(0.9, 0.55, 0.2)],
        [Vector3(0.07, 0.2428, 0.1925), Vector3(-0.115, -0.0586, 0), YELLOW],
        [Vector3(0.07, 0.2305, 0.1925), Vector3(-0.035, -0.0647, 0), RED],
        [Vector3(0.09, 0.2345, 0.1925), Vector3(0.055, -0.0628, 0), PINK],
        [Vector3(0.07, 0.2499, 0.1925), Vector3(0.145, -0.055, 0), Color(0.5, 0.3, 0.6)],
        [Vector3(0.07, 0.2589, 0.1925), Vector3(-0.395, 0.3494, 0), RED],
        [Vector3(0.05, 0.2838, 0.1925), Vector3(-0.325, 0.3619, 0), Color(0.5, 0.3, 0.6)],
        [Vector3(0.05, 0.243, 0.1925), Vector3(-0.265, 0.3415, 0), Color(0.9, 0.55, 0.2)],
        [Vector3(0.09, 0.2728, 0.1925), Vector3(-0.185, 0.3564, 0), WHITE],
        [Vector3(0.05, 0.2506, 0.1925), Vector3(0.015, 0.3453, 0), GREEN],
        [Vector3(0.05, 0.2818, 0.1925), Vector3(0.195, 0.3609, 0), WHITE],
        [Vector3(0.07, 0.2781, 0.1925), Vector3(0.265, 0.359, 0), PINK],
        [Vector3(0.05, 0.2472, 0.1925), Vector3(0.335, 0.3436, 0), Color(0.5, 0.3, 0.6)],
    ],
    "door": [
        [Vector3(0.95, 2.05, 0.06), Vector3(0, 0, 0), Color(0.6, 0.42, 0.28)],
        [Vector3(0.7, 0.8, 0.01), Vector3(0, 0.5, 0.035), Color(0.5, 0.35, 0.22)],
        [Vector3(0.7, 0.8, 0.01), Vector3(0, -0.5, 0.035), Color(0.5, 0.35, 0.22)],
        [Vector3(1, 0.05, 0.1), Vector3(0, 1.025, 0), DARK],
        [Vector3(0.04, 2.1, 0.1), Vector3(-0.48, 0, 0), DARK],
        [Vector3(0.04, 2.1, 0.1), Vector3(0.48, 0, 0), DARK],
        [Vector3(0.05, 0.05, 0.1), Vector3(0.38, 0, 0.04), METAL],
    ],
    "ladder": [
        [Vector3(0.05, 2.4, 0.05), Vector3(-0.2, 0, 0), WOOD],
        [Vector3(0.05, 2.4, 0.05), Vector3(0.2, 0, 0), WOOD],
        [Vector3(0.4, 0.03, 0.04), Vector3(0, -1.05, 0), DARK],
        [Vector3(0.4, 0.03, 0.04), Vector3(0, -0.75, 0), DARK],
        [Vector3(0.4, 0.03, 0.04), Vector3(0, -0.45, 0), DARK],
        [Vector3(0.4, 0.03, 0.04), Vector3(0, -0.15, 0), DARK],
        [Vector3(0.4, 0.03, 0.04), Vector3(0, 0.15, 0), DARK],
        [Vector3(0.4, 0.03, 0.04), Vector3(0, 0.45, 0), DARK],
        [Vector3(0.4, 0.03, 0.04), Vector3(0, 0.75, 0), DARK],
        [Vector3(0.4, 0.03, 0.04), Vector3(0, 1.05, 0), DARK],
    ],
    "stepladder": [
        [Vector3(0.5, 0.04, 0.25), Vector3(0, 0.48, -0.1), METAL],
        [Vector3(0.04, 0.96, 0.04), Vector3(-0.22, 0, 0.27), METAL],
        [Vector3(0.04, 0.96, 0.04), Vector3(0.22, 0, 0.27), METAL],
        [Vector3(0.04, 0.96, 0.04), Vector3(-0.22, 0, -0.3), METAL],
        [Vector3(0.04, 0.96, 0.04), Vector3(0.22, 0, -0.3), METAL],
        [Vector3(0.4, 0.03, 0.18), Vector3(0, -0.35, 0.27), WOOD],
        [Vector3(0.4, 0.03, 0.18), Vector3(0, -0.05, 0.27), WOOD],
        [Vector3(0.4, 0.03, 0.18), Vector3(0, 0.25, 0.27), WOOD],
    ],
    "mirror": [
        [Vector3(0.6, 1.5, 0.04), Vector3(0, 0, 0), DARK],
        [Vector3(0.5, 1.4, 0.01), Vector3(0, 0, 0.025), Color(0.75, 0.88, 0.95)],
        [Vector3(0.05, 0.04, 0.3), Vector3(-0.2, -0.78, 0.1), DARK],
        [Vector3(0.05, 0.04, 0.3), Vector3(0.2, -0.78, 0.1), DARK],
    ],
    "wooden_fence": [
        [Vector3(0.1, 0.9, 0.1), Vector3(-0.95, 0, 0), DARK],
        [Vector3(0.1, 0.9, 0.1), Vector3(0.95, 0, 0), DARK],
        [Vector3(2, 0.1, 0.04), Vector3(0, 0.2, -0.03), WOOD],
        [Vector3(2, 0.1, 0.04), Vector3(0, -0.2, -0.03), WOOD],
        [Vector3(0.1, 0.8, 0.03), Vector3(-0.84, 0, 0.03), WOOD],
        [Vector3(0.1, 0.8, 0.03), Vector3(-0.6, 0, 0.03), WOOD],
        [Vector3(0.1, 0.8, 0.03), Vector3(-0.36, 0, 0.03), WOOD],
        [Vector3(0.1, 0.8, 0.03), Vector3(-0.12, 0, 0.03), WOOD],
        [Vector3(0.1, 0.8, 0.03), Vector3(0.12, 0, 0.03), WOOD],
        [Vector3(0.1, 0.8, 0.03), Vector3(0.36, 0, 0.03), WOOD],
        [Vector3(0.1, 0.8, 0.03), Vector3(0.6, 0, 0.03), WOOD],
        [Vector3(0.1, 0.8, 0.03), Vector3(0.84, 0, 0.03), WOOD],
    ],
    "heavy_box": [
        [Vector3(1, 1, 1), Vector3(0, 0, 0), Color(0.55, 0.4, 0.25)],
        [Vector3(1.02, 0.08, 1.02), Vector3(0, 0.4, 0), DARK],
        [Vector3(1.02, 0.08, 1.02), Vector3(0, -0.4, 0), DARK],
        [Vector3(0.08, 1.02, 0.08), Vector3(-0.46, 0, -0.46), DARK],
        [Vector3(0.08, 1.02, 0.08), Vector3(0.46, 0, -0.46), DARK],
        [Vector3(0.08, 1.02, 0.08), Vector3(-0.46, 0, 0.46), DARK],
        [Vector3(0.08, 1.02, 0.08), Vector3(0.46, 0, 0.46), DARK],
        [Vector3(0.3, 0.2, 0.01), Vector3(0, 0, 0.505), YELLOW],
    ],
    "mannequin": [
        [Vector3(0.4, 0.03, 0.3), Vector3(0, -0.885, 0), GREY],
        [Vector3(0.12, 0.85, 0.12), Vector3(-0.08, -0.45, 0), Color(0.85, 0.8, 0.7)],
        [Vector3(0.12, 0.85, 0.12), Vector3(0.08, -0.45, 0), Color(0.85, 0.8, 0.7)],
        [Vector3(0.4, 0.6, 0.2), Vector3(0, 0.3, 0), Color(0.85, 0.8, 0.7)],
        [Vector3(0.1, 0.55, 0.1), Vector3(-0.27, 0.3, 0), Color(0.85, 0.8, 0.7)],
        [Vector3(0.1, 0.55, 0.1), Vector3(0.27, 0.3, 0), Color(0.85, 0.8, 0.7)],
        [Vector3(0.08, 0.1, 0.08), Vector3(0, 0.65, 0), Color(0.85, 0.8, 0.7)],
        [Vector3(0.22, 0.25, 0.22), Vector3(0, 0.775, 0), Color(0.85, 0.8, 0.7)],
    ],
    "tall_plant": [
        [Vector3(0.35, 0.4, 0.35), Vector3(0, -0.6, 0), TERRA],
        [Vector3(0.3, 0.02, 0.3), Vector3(0, -0.4, 0), SOIL],
        [Vector3(0.06, 0.9, 0.06), Vector3(0, 0.05, 0), DARK],
        [Vector3(0.4, 0.3, 0.4), Vector3(0, 0.55, 0), Color(0.2, 0.55, 0.25)],
        [Vector3(0.5, 0.25, 0.3), Vector3(0, 0.25, 0), Color(0.35, 0.7, 0.3)],
        [Vector3(0.3, 0.25, 0.5), Vector3(0, 0, 0), Color(0.2, 0.55, 0.25)],
    ],
    "small_plant": [
        [Vector3(0.2, 0.15, 0.2), Vector3(0, -0.125, 0), TERRA],
        [Vector3(0.03, 0.15, 0.03), Vector3(0, 0.025, 0), GREEN],
        [Vector3(0.3, 0.1, 0.2), Vector3(0, 0.05, 0), Color(0.2, 0.55, 0.25)],
        [Vector3(0.2, 0.12, 0.3), Vector3(0, 0.14, 0), Color(0.35, 0.7, 0.3)],
    ],
    "small_tree": [
        [Vector3(0.5, 0.4, 0.5), Vector3(0, -0.7, 0), TERRA],
        [Vector3(0.44, 0.02, 0.44), Vector3(0, -0.5, 0), SOIL],
        [Vector3(0.1, 0.9, 0.1), Vector3(0, -0.05, 0), DARK],
        [Vector3(0.9, 0.5, 0.9), Vector3(0, 0.65, 0), Color(0.2, 0.55, 0.25)],
        [Vector3(0.65, 0.3, 0.65), Vector3(0, 0.3, 0), Color(0.35, 0.7, 0.3)],
    ],
}

# Food models, same format as PARTS but each part sits on y = 0 (bottom of the item).
# A 4th entry "cyl" makes the part a cylinder (size.x = diameter, size.y = height).
# h / w = pickup box height and width. Names must match ITEMS in stats.gd.
const BUN := Color(0.84, 0.6, 0.28)
const FOOD := {
    "Milk": {"h": 0.25, "w": 0.16, "parts": [
        [Vector3(0.09, 0.2, 0.09), Vector3(0, 0.1, 0), Color(0.94, 0.96, 1.0)],
        [Vector3(0.091, 0.07, 0.091), Vector3(0, 0.09, 0), BLUE],
        [Vector3(0.09, 0.05, 0.09), Vector3(0, 0.225, 0), Color(0.85, 0.9, 0.98)],
    ]},
    "Juice": {"h": 0.25, "w": 0.16, "parts": [
        [Vector3(0.09, 0.2, 0.09), Vector3(0, 0.1, 0), Color(0.98, 0.65, 0.15)],
        [Vector3(0.091, 0.07, 0.091), Vector3(0, 0.09, 0), GREEN],
        [Vector3(0.09, 0.05, 0.09), Vector3(0, 0.225, 0), Color(0.98, 0.8, 0.45)],
    ]},
    "Soda": {"h": 0.14, "w": 0.16, "parts": [
        [Vector3(0.07, 0.12, 0.07), Vector3(0, 0.06, 0), Color(0.85, 0.12, 0.12), "cyl"],
        [Vector3(0.071, 0.03, 0.071), Vector3(0, 0.06, 0), WHITE, "cyl"],
        [Vector3(0.062, 0.01, 0.062), Vector3(0, 0.125, 0), METAL, "cyl"],
    ]},
    "Water bottle": {"h": 0.23, "w": 0.16, "parts": [
        [Vector3(0.07, 0.2, 0.07), Vector3(0, 0.1, 0), Color(0.65, 0.82, 0.96), "cyl"],
        [Vector3(0.04, 0.03, 0.04), Vector3(0, 0.215, 0), BLUE, "cyl"],
    ]},
    "Cheese": {"h": 0.07, "w": 0.18, "parts": [
        [Vector3(0.16, 0.06, 0.1), Vector3(0, 0.03, 0), Color(0.97, 0.82, 0.28)],
        [Vector3(0.04, 0.01, 0.04), Vector3(0.03, 0.065, 0.01), Color(0.8, 0.6, 0.1)],
    ]},
    "Apple": {"h": 0.1, "w": 0.16, "parts": [
        [Vector3(0.08, 0.07, 0.08), Vector3(0, 0.035, 0), Color(0.8, 0.12, 0.1), "cyl"],
        [Vector3(0.01, 0.03, 0.01), Vector3(0, 0.085, 0), DARK],
    ]},
    "Bread": {"h": 0.13, "w": 0.3, "parts": [
        [Vector3(0.3, 0.09, 0.13), Vector3(0, 0.045, 0), Color(0.78, 0.55, 0.27)],
        [Vector3(0.3, 0.04, 0.13), Vector3(0, 0.11, 0), Color(0.7, 0.46, 0.2)],
    ]},
    "Cereal": {"h": 0.28, "w": 0.2, "parts": [
        [Vector3(0.18, 0.28, 0.06), Vector3(0, 0.14, 0), YELLOW],
        [Vector3(0.181, 0.1, 0.061), Vector3(0, 0.14, 0), RED],
    ]},
    "Chips": {"h": 0.24, "w": 0.2, "parts": [
        [Vector3(0.17, 0.24, 0.05), Vector3(0, 0.12, 0), Color(0.88, 0.3, 0.2)],
        [Vector3(0.171, 0.07, 0.051), Vector3(0, 0.12, 0), YELLOW],
    ]},
    "Canned beans": {"h": 0.12, "w": 0.16, "parts": [
        [Vector3(0.08, 0.11, 0.08), Vector3(0, 0.055, 0), Color(0.7, 0.2, 0.15), "cyl"],
        [Vector3(0.081, 0.06, 0.081), Vector3(0, 0.055, 0), Color(0.92, 0.85, 0.7), "cyl"],
    ]},
    "Energy bar": {"h": 0.04, "w": 0.16, "parts": [
        [Vector3(0.14, 0.02, 0.05), Vector3(0, 0.01, 0), Color(0.2, 0.6, 0.3)],
        [Vector3(0.141, 0.021, 0.02), Vector3(0, 0.01, 0), YELLOW],
    ]},
    "Coffee": {"h": 0.11, "w": 0.16, "parts": [
        [Vector3(0.08, 0.1, 0.08), Vector3(0, 0.05, 0), Color(0.96, 0.96, 0.96), "cyl"],
        [Vector3(0.07, 0.01, 0.07), Vector3(0, 0.1, 0), Color(0.3, 0.2, 0.12), "cyl"],
    ]},
    "Pizza": {"h": 0.08, "w": 0.36, "parts": [
        [Vector3(0.34, 0.03, 0.34), Vector3(0, 0.015, 0), Color(0.78, 0.62, 0.4)],
        [Vector3(0.32, 0.02, 0.32), Vector3(0, 0.04, 0), Color(0.82, 0.58, 0.28), "cyl"],
        [Vector3(0.27, 0.012, 0.27), Vector3(0, 0.056, 0), Color(0.97, 0.76, 0.3), "cyl"],
        [Vector3(0.06, 0.012, 0.06), Vector3(-0.06, 0.065, -0.06), Color(0.72, 0.16, 0.1), "cyl"],
        [Vector3(0.06, 0.012, 0.06), Vector3(0.07, 0.065, -0.04), Color(0.72, 0.16, 0.1), "cyl"],
        [Vector3(0.06, 0.012, 0.06), Vector3(-0.03, 0.065, 0.07), Color(0.72, 0.16, 0.1), "cyl"],
        [Vector3(0.06, 0.012, 0.06), Vector3(0.07, 0.065, 0.07), Color(0.72, 0.16, 0.1), "cyl"],
    ]},
    "Burger": {"h": 0.115, "w": 0.18, "parts": [
        [Vector3(0.15, 0.03, 0.15), Vector3(0, 0.015, 0), BUN, "cyl"],
        [Vector3(0.155, 0.025, 0.155), Vector3(0, 0.0425, 0), Color(0.35, 0.2, 0.1), "cyl"],
        [Vector3(0.16, 0.008, 0.16), Vector3(0, 0.059, 0), Color(0.98, 0.8, 0.2)],
        [Vector3(0.16, 0.01, 0.16), Vector3(0, 0.068, 0), GREEN, "cyl"],
        [Vector3(0.15, 0.04, 0.15), Vector3(0, 0.093, 0), BUN, "cyl"],
    ]},
    "Fries": {"h": 0.18, "w": 0.16, "parts": [
        [Vector3(0.1, 0.1, 0.06), Vector3(0, 0.05, 0), RED],
        [Vector3(0.014, 0.08, 0.014), Vector3(-0.035, 0.135, 0.01), Color(0.97, 0.8, 0.3)],
        [Vector3(0.014, 0.08, 0.014), Vector3(-0.02, 0.145, -0.01), Color(0.97, 0.8, 0.3)],
        [Vector3(0.014, 0.08, 0.014), Vector3(-0.005, 0.135, 0.01), Color(0.97, 0.8, 0.3)],
        [Vector3(0.014, 0.08, 0.014), Vector3(0.01, 0.145, -0.01), Color(0.97, 0.8, 0.3)],
        [Vector3(0.014, 0.08, 0.014), Vector3(0.025, 0.135, 0.01), Color(0.97, 0.8, 0.3)],
        [Vector3(0.014, 0.08, 0.014), Vector3(0.04, 0.145, -0.01), Color(0.97, 0.8, 0.3)],
    ]},
    # --- served on a plate (cafeteria line) ---
    "Chicken tenders": {"h": 0.05, "w": 0.28, "parts": [
        [Vector3(0.28, 0.015, 0.28), Vector3(0, 0.0075, 0), PLATE, "cyl"],
        [Vector3(0.15, 0.03, 0.05), Vector3(-0.02, 0.03, -0.06), Color(0.85, 0.55, 0.2)],
        [Vector3(0.15, 0.03, 0.05), Vector3(0.0, 0.03, 0.0), Color(0.82, 0.5, 0.18)],
        [Vector3(0.15, 0.03, 0.05), Vector3(-0.02, 0.03, 0.06), Color(0.85, 0.55, 0.2)],
        [Vector3(0.06, 0.02, 0.06), Vector3(0.1, 0.025, 0.0), Color(0.7, 0.2, 0.1), "cyl"],
    ]},
    "Meatballs": {"h": 0.07, "w": 0.28, "parts": [
        [Vector3(0.28, 0.015, 0.28), Vector3(0, 0.0075, 0), PLATE, "cyl"],
        [Vector3(0.06, 0.05, 0.06), Vector3(-0.05, 0.04, -0.05), Color(0.5, 0.28, 0.15), "cyl"],
        [Vector3(0.06, 0.05, 0.06), Vector3(0.01, 0.04, -0.06), Color(0.5, 0.28, 0.15), "cyl"],
        [Vector3(0.06, 0.05, 0.06), Vector3(0.07, 0.04, -0.03), Color(0.5, 0.28, 0.15), "cyl"],
        [Vector3(0.06, 0.05, 0.06), Vector3(-0.03, 0.04, 0.04), Color(0.5, 0.28, 0.15), "cyl"],
        [Vector3(0.06, 0.05, 0.06), Vector3(0.04, 0.04, 0.05), Color(0.5, 0.28, 0.15), "cyl"],
        [Vector3(0.05, 0.015, 0.05), Vector3(-0.1, 0.022, 0.0), Color(0.7, 0.1, 0.2), "cyl"],
    ]},
    "Mac & Cheese": {"h": 0.07, "w": 0.28, "parts": [
        [Vector3(0.28, 0.015, 0.28), Vector3(0, 0.0075, 0), PLATE, "cyl"],
        [Vector3(0.2, 0.045, 0.2), Vector3(0, 0.0375, 0), Color(0.97, 0.72, 0.2), "cyl"],
    ]},
    "Veggie medallions": {"h": 0.05, "w": 0.28, "parts": [
        [Vector3(0.28, 0.015, 0.28), Vector3(0, 0.0075, 0), PLATE, "cyl"],
        [Vector3(0.09, 0.025, 0.09), Vector3(-0.05, 0.0275, -0.03), Color(0.5, 0.55, 0.25), "cyl"],
        [Vector3(0.09, 0.025, 0.09), Vector3(0.05, 0.0275, -0.02), Color(0.5, 0.55, 0.25), "cyl"],
        [Vector3(0.09, 0.025, 0.09), Vector3(0.0, 0.0275, 0.05), Color(0.5, 0.55, 0.25), "cyl"],
    ]},
    "Mashed potatoes": {"h": 0.1, "w": 0.28, "parts": [
        [Vector3(0.28, 0.015, 0.28), Vector3(0, 0.0075, 0), PLATE, "cyl"],
        [Vector3(0.17, 0.06, 0.17), Vector3(0, 0.045, 0), Color(0.97, 0.93, 0.78), "cyl"],
        [Vector3(0.08, 0.015, 0.08), Vector3(0, 0.0825, 0), Color(0.45, 0.28, 0.15), "cyl"],
    ]},
    "Garlic toast": {"h": 0.06, "w": 0.28, "parts": [
        [Vector3(0.28, 0.015, 0.28), Vector3(0, 0.0075, 0), PLATE, "cyl"],
        [Vector3(0.15, 0.02, 0.15), Vector3(-0.03, 0.025, 0), Color(0.88, 0.68, 0.32)],
        [Vector3(0.15, 0.02, 0.15), Vector3(0.03, 0.045, 0.01), Color(0.9, 0.7, 0.34)],
    ]},
    # --- fruit (can drop seeds when eaten, see farming.gd) ---
    "Banana": {"h": 0.06, "w": 0.22, "parts": [
        [Vector3(0.06, 0.03, 0.04), Vector3(-0.07, 0.03, 0), Color(0.97, 0.85, 0.25)],
        [Vector3(0.1, 0.03, 0.04), Vector3(0, 0.015, 0), Color(0.97, 0.85, 0.25)],
        [Vector3(0.06, 0.03, 0.04), Vector3(0.07, 0.03, 0), Color(0.97, 0.85, 0.25)],
        [Vector3(0.015, 0.015, 0.015), Vector3(-0.105, 0.045, 0), DARK],
        [Vector3(0.015, 0.015, 0.015), Vector3(0.105, 0.045, 0), DARK],
    ]},
    "Orange": {"h": 0.09, "w": 0.16, "parts": [
        [Vector3(0.08, 0.075, 0.08), Vector3(0, 0.0375, 0), Color(0.98, 0.58, 0.1), "cyl"],
        [Vector3(0.015, 0.01, 0.015), Vector3(0, 0.08, 0), GREEN, "cyl"],
    ]},
    "Pear": {"h": 0.13, "w": 0.14, "parts": [
        [Vector3(0.08, 0.05, 0.08), Vector3(0, 0.025, 0), Color(0.72, 0.8, 0.25), "cyl"],
        [Vector3(0.05, 0.05, 0.05), Vector3(0, 0.075, 0), Color(0.72, 0.8, 0.25), "cyl"],
        [Vector3(0.01, 0.025, 0.01), Vector3(0, 0.115, 0), DARK],
    ]},
    "Lemon": {"h": 0.08, "w": 0.14, "parts": [
        [Vector3(0.07, 0.065, 0.07), Vector3(0, 0.0325, 0), Color(0.98, 0.9, 0.2), "cyl"],
        [Vector3(0.02, 0.012, 0.02), Vector3(0, 0.071, 0), Color(0.85, 0.75, 0.1), "cyl"],
    ]},
    "Strawberry": {"h": 0.075, "w": 0.14, "parts": [
        [Vector3(0.035, 0.025, 0.035), Vector3(0, 0.0125, 0), Color(0.9, 0.15, 0.2), "cyl"],
        [Vector3(0.06, 0.035, 0.06), Vector3(0, 0.0425, 0), Color(0.9, 0.15, 0.2), "cyl"],
        [Vector3(0.05, 0.01, 0.05), Vector3(0, 0.065, 0), GREEN, "cyl"],
    ]},
    "Grapes": {"h": 0.1, "w": 0.14, "parts": [
        [Vector3(0.03, 0.03, 0.03), Vector3(-0.025, 0.015, 0), Color(0.45, 0.2, 0.6), "cyl"],
        [Vector3(0.03, 0.03, 0.03), Vector3(0.025, 0.015, 0), Color(0.45, 0.2, 0.6), "cyl"],
        [Vector3(0.03, 0.03, 0.03), Vector3(0, 0.015, 0.03), Color(0.45, 0.2, 0.6), "cyl"],
        [Vector3(0.03, 0.03, 0.03), Vector3(0, 0.015, -0.03), Color(0.45, 0.2, 0.6), "cyl"],
        [Vector3(0.03, 0.03, 0.03), Vector3(-0.015, 0.045, 0), Color(0.5, 0.25, 0.65), "cyl"],
        [Vector3(0.03, 0.03, 0.03), Vector3(0.015, 0.045, 0), Color(0.5, 0.25, 0.65), "cyl"],
        [Vector3(0.03, 0.03, 0.03), Vector3(0, 0.045, 0.02), Color(0.5, 0.25, 0.65), "cyl"],
        [Vector3(0.03, 0.03, 0.03), Vector3(0, 0.072, 0), Color(0.55, 0.3, 0.7), "cyl"],
        [Vector3(0.01, 0.03, 0.01), Vector3(0, 0.1, 0), DARK],
    ]},
    "Peach": {"h": 0.09, "w": 0.16, "parts": [
        [Vector3(0.08, 0.075, 0.08), Vector3(0, 0.0375, 0), Color(0.98, 0.72, 0.5), "cyl"],
        [Vector3(0.081, 0.04, 0.081), Vector3(0, 0.045, 0), Color(0.95, 0.5, 0.4), "cyl"],
        [Vector3(0.03, 0.01, 0.015), Vector3(0.02, 0.08, 0), GREEN],
    ]},
    # --- healing (stats.gd ITEMS "health": Use / Eat button says Heal) ---
    # Med kit: a red case with a white cross on the lid, a grey strap at each end and a grey handle on the back edge.
    # "label" is a flat Label3D on the lid ("FIRST AID"); the bag / build pictures are drawn from the parts only.
    "Med kit": {"h": 0.1, "w": 0.3, "label": {"text": "FIRST AID", "pos": Vector3(0, 0.0945, 0.072), "size": 28, "pixel": 0.0005}, "parts": [
        [Vector3(0.3, 0.09, 0.21), Vector3(0, 0.045, 0), Color(0.86, 0.13, 0.11)],
        [Vector3(0.032, 0.092, 0.214), Vector3(-0.095, 0.046, 0), Color(0.8, 0.8, 0.82)],
        [Vector3(0.032, 0.092, 0.214), Vector3(0.095, 0.046, 0), Color(0.8, 0.8, 0.82)],
        [Vector3(0.1, 0.004, 0.03), Vector3(0, 0.092, -0.02), Color(0.97, 0.97, 0.97)],
        [Vector3(0.03, 0.004, 0.1), Vector3(0, 0.092, -0.02), Color(0.97, 0.97, 0.97)],
        [Vector3(0.1, 0.014, 0.014), Vector3(0, 0.06, -0.14), Color(0.8, 0.8, 0.82)],
        [Vector3(0.014, 0.014, 0.04), Vector3(-0.043, 0.06, -0.122), Color(0.8, 0.8, 0.82)],
        [Vector3(0.014, 0.014, 0.04), Vector3(0.043, 0.06, -0.122), Color(0.8, 0.8, 0.82)],
    ]},
}
# What a stocked fridge holds, and the height of each shelf inside it.
const FRIDGE_FOODS := ["Milk", "Milk", "Juice", "Soda", "Water bottle", "Cheese", "Apple", "Orange", "Pear", "Grapes", "Strawberry"]
const FRIDGE_SHELVES := [0.56, 0.21, -0.14, -0.49, -0.86]

# How many times you have to dismantle a kind of furniture before you learn its schematic.
# Small things teach fast (1-2), big things take many (6-8). Anything missing from the
# table falls back to a number worked out from its volume (see learn_needed).
const LEARN := {
    "shelf": 5,
    "table": 4,
    "glass_table": 4,
    "chair": 2,
    "pallet": 3,
    "bed": 6,
    "lamp": 2,
    "sofa": 6,
    "armchair": 4,
    "coffee_table": 3,
    "tv_stand": 4,
    "rug": 4,
    "nightstand": 2,
    "wardrobe": 7,
    "bench": 4,
    "lawn_chair": 2,
    "parasol_table": 5,
    "grill": 3,
    "planter": 2,
    "flower_bed": 5,
    "birdbath": 3,
    "counter": 4,
    "fridge": 5,
    "stove": 4,
    "bathtub": 5,
    "toilet": 2,
    "sink": 3,
    "toy_box": 3,
    "kids_table": 2,
    "kids_chair": 1,
    "blocks": 1,
    "playmat": 3,
    "cafe_table": 5,
    "cafe_chair": 2,
    "pot": 1,
    "small_planter": 2,
    "stool": 1,
    "bar_stool": 2,
    "office_chair": 2,
    "bar_chair": 2,
    "office_desk": 4,
    "picnic_table": 5,
    "bar_table": 3,
    "small_bench": 2,
    "short_couch": 5,
    "corner_sofa": 8,
    "queen_bed": 7,
    "bunk_bed": 8,
    "beanbag": 3,
    "footstool": 1,
    "blahaj": 1,
    "long_rug": 3,
    "microwave": 1,
    "toaster": 1,
    "table_lamp": 1,
    "lantern": 1,
    "worklight": 2,
    "tv": 2,
    "box_tv": 2,
    "bookshelf": 6,
    "small_bookshelf": 3,
    "door": 4,
    "ladder": 3,
    "stepladder": 2,
    "mirror": 2,
    "wooden_fence": 3,
    "heavy_box": 7,
    "mannequin": 3,
    "tall_plant": 2,
    "small_plant": 1,
    "small_tree": 4,
}
# Known from the start: floors and walls (the basic building pieces). Everything else is learned by dismantling.
const START_KNOWN := ["floor", "half_floor", "quarter_floor", "ceiling", "wall", "half_wall", "narrow_wall", "stairs", "narrow_stairs", "window_wall", "window_wall_left", "window_wall_right", "door_wall", "door_wall_left", "door_wall_right", "door", "glass_window"]

# Where seeds go in a pot or planter (relative to the piece's centre). See farming.gd.
const PLANT_SLOTS := {
    "pot": [Vector3(0, 0.21, 0)],
    "planter": [Vector3(0, 0.26, 0)],
    "small_planter": [Vector3(-0.22, 0.16, 0), Vector3(0.22, 0.16, 0)],
}

static func learn_needed(piece: String) -> int:
    if LEARN.has(piece):
        return int(LEARN[piece])
    var s: Vector3 = SIZE[piece]
    return clampi(int(round(1.0 + s.x * s.y * s.z * 1.5)), 1, 8)

static var _mesh_cache := {}
static var _piece_mat: StandardMaterial3D
static var _glass_piece_mat: StandardMaterial3D

static func text_of(d: Dictionary) -> String:
    var out = PackedStringArray()
    for k in d:
        out.append("%s %d" % [k, d[k]])
    return ", ".join(out)

static func _mesh(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
    var mi = MeshInstance3D.new()
    var m = BoxMesh.new()
    m.size = size
    mi.mesh = m
    mi.position = pos
    var mat = StandardMaterial3D.new()
    mat.albedo_color = color
    mi.material_override = mat
    return mi

# A box that can glow: emission is off until set_power() turns it on.
static func glow_mesh(size: Vector3, pos: Vector3, color: Color, emit: Color, energy: float) -> MeshInstance3D:
    var mi = _mesh(size, pos, color)
    var mat: StandardMaterial3D = mi.material_override
    mat.emission = emit
    mat.emission_energy_multiplier = energy
    mat.emission_enabled = false
    return mi

# All boxes (and cylinders) of a model baked into ONE mesh with vertex colors, cached
# per key. One draw call per piece instead of one per part keeps big worlds cheap.
static func _merge_parts(key: String, parts: Array) -> ArrayMesh:
    if _mesh_cache.has(key):
        return _mesh_cache[key]
    var verts = PackedVector3Array()
    var norms = PackedVector3Array()
    var cols = PackedColorArray()
    var idx = PackedInt32Array()
    for part in parts:
        var arr: Array
        if part.size() > 3 and part[3] == "cyl":
            var cm = CylinderMesh.new()
            cm.top_radius = part[0].x * 0.5
            cm.bottom_radius = part[0].x * 0.5
            cm.height = part[0].y
            cm.radial_segments = 12
            cm.rings = 1
            arr = cm.get_mesh_arrays()
        else:
            var bm = BoxMesh.new()
            bm.size = part[0]
            arr = bm.get_mesh_arrays()
        var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
        var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
        var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
        var base = verts.size()
        for i in v.size():
            verts.append(v[i] + part[1])
            norms.append(n[i])
            cols.append(part[2])
        for i in ix:
            idx.append(i + base)
    var arrays = []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = verts
    arrays[Mesh.ARRAY_NORMAL] = norms
    arrays[Mesh.ARRAY_COLOR] = cols
    arrays[Mesh.ARRAY_INDEX] = idx
    var mesh = ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    _mesh_cache[key] = mesh
    return mesh

static func _merged(piece: String) -> ArrayMesh:
    return _merge_parts(piece, PARTS[piece])

# Same as _vertex_mat but the vertex alpha counts: the glass table top is see-through, its metal legs are solid.
static func _glass_vertex_mat() -> StandardMaterial3D:
    if _glass_piece_mat == null:
        _glass_piece_mat = StandardMaterial3D.new()
        _glass_piece_mat.vertex_color_use_as_albedo = true
        _glass_piece_mat.vertex_color_is_srgb = true
        _glass_piece_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        _glass_piece_mat.roughness = 0.05
    return _glass_piece_mat

static func _vertex_mat() -> StandardMaterial3D:
    if _piece_mat == null:
        _piece_mat = StandardMaterial3D.new()
        _piece_mat.vertex_color_use_as_albedo = true
        _piece_mat.vertex_color_is_srgb = true
    return _piece_mat

# A grabbable food item (meta "item"). Its origin is the bottom of the item.
static func make_food(food: String) -> StaticBody3D:
    var body = StaticBody3D.new()
    body.set_meta("item", food)
    var def: Dictionary = FOOD[food]
    var mi = MeshInstance3D.new()
    mi.mesh = _merge_parts("food_" + food, def["parts"])
    mi.material_override = _vertex_mat()
    body.add_child(mi)
    var h: float = def["h"]
    var w: float = def["w"]
    var cs = CollisionShape3D.new()
    var bs = BoxShape3D.new()
    bs.size = Vector3(w, h, w)
    cs.shape = bs
    cs.position.y = h * 0.5
    body.add_child(cs)
    if def.has("label"):
        # Printed text on top of the item (the Med kit's "FIRST AID"): a flat Label3D, readable from the front.
        var lb: Dictionary = def["label"]
        var l3 = Label3D.new()
        l3.text = str(lb["text"])
        l3.font_size = int(lb.get("size", 32))
        l3.pixel_size = float(lb.get("pixel", 0.0005))
        l3.position = lb["pos"]
        l3.rotation_degrees = Vector3(-90, 0, 0)
        l3.shaded = false
        l3.double_sided = false
        l3.alpha_cut = Label3D.ALPHA_CUT_DISCARD
        body.add_child(l3)
    return body

# ---------- switches: lamps, TVs, menu screens, cafeteria lights ----------
# A switchable body carries meta: interact = "power", label, on, and the lists
# glows (emissive meshes), bulbs (lights, each with meta "base" energy), labels (Label3D).

static func set_power(body: Node, on: bool) -> void:
    body.set_meta("on", on)
    for g in body.get_meta("glows", []):
        if is_instance_valid(g):
            var m = g.material_override
            if m is StandardMaterial3D:
                m.emission_enabled = on
    for l in body.get_meta("bulbs", []):
        if is_instance_valid(l):
            l.light_energy = float(l.get_meta("base", 1.0)) if on else 0.0
            if not l.is_in_group("store_lights"):
                l.visible = on
    for n in body.get_meta("labels", []):
        if is_instance_valid(n):
            n.visible = on

static func set_fridge_open(body: Node, open: bool, animate: bool = false) -> void:
    body.set_meta("open", open)
    var hinge: Node3D = body.get_node_or_null("Hinge")
    if hinge != null:
        var target = deg_to_rad(-105.0) if open else 0.0
        if animate and body.is_inside_tree():
            var tw = body.create_tween()
            tw.tween_property(hinge, "rotation:y", target, 0.3)
        else:
            hinge.rotation.y = target
    var contents: Node3D = body.get_node_or_null("Contents")
    if contents != null:
        contents.visible = open
        # Food in a closed fridge can't be aimed at (no collision layer).
        for it in contents.get_children():
            if it is CollisionObject3D:
                it.collision_layer = 1 if open else 0

# Click "Use" on something with meta "interact". Returns a message for the toast.
static func interact(body: Node) -> String:
    match str(body.get_meta("interact", "")):
        "power":
            var on = not bool(body.get_meta("on", false))
            set_power(body, on)
            return "%s %s" % [str(body.get_meta("label", "Light")), "on" if on else "off"]
        "fridge":
            var o = not bool(body.get_meta("open", false))
            set_fridge_open(body, o, true)
            return "Fridge opened" if o else "Fridge closed"
        "door":
            return door_use(body)
    return ""

static func use_hint(body: Node) -> String:
    match str(body.get_meta("interact", "")):
        "sit":
            return "Use (sit down)"
        "lie":
            return "Use (lie down)"
        "power":
            return "Use (switch off)" if bool(body.get_meta("on", false)) else "Use (switch on)"
        "fridge":
            return "Use (close)" if bool(body.get_meta("open", false)) else "Use (open)"
        "door":
            if bool(body.get_meta("locked", false)):
                return "Use (locked), Unlock"
            return ("Use (close), Lock" if bool(body.get_meta("open", false)) else "Use (open), Lock")
    return ""

# Fill a fridge's shelves with food (replaces whatever is inside). The same seed_text
# always gives the same shelves; items already taken (in `removed`) stay gone.
static func stock_fridge(body: Node, seed_text: String, removed: Dictionary, pool: Array = FRIDGE_FOODS) -> void:
    var contents: Node3D = body.get_node_or_null("Contents")
    if contents == null:
        return
    for c in contents.get_children():
        contents.remove_child(c)
        c.queue_free()
    var rng = RandomNumberGenerator.new()
    rng.seed = hash(seed_text)
    var n = 0
    for sy in FRIDGE_SHELVES:
        for slot in 3:
            n += 1
            var roll = rng.randf()
            var pick = rng.randi()
            var jx = rng.randf_range(-0.03, 0.03)
            var jz = rng.randf_range(-0.12, 0.12)
            var uid = "%s_i%d" % [seed_text, n]
            if roll > 0.65 or removed.has(uid):
                continue
            var it = make_food(str(pool[pick % pool.size()]))
            it.position = Vector3(-0.24 + slot * 0.24 + jx, float(sy), jz)
            it.set_meta("uid", uid)
            contents.add_child(it)
    set_fridge_open(body, bool(body.get_meta("open", false)))

static func _setup_lamp(body: StaticBody3D) -> void:
    var shade = glow_mesh(Vector3(0.4, 0.25, 0.4), Vector3(0, 0.68, 0), Color(0.95, 0.85, 0.6), Color(1.0, 0.85, 0.55), 1.4)
    body.add_child(shade)
    var l = OmniLight3D.new()
    l.position = Vector3(0, 0.6, 0)
    l.omni_range = 6.0
    l.light_energy = 0.8
    l.light_color = Color(1.0, 0.85, 0.6)
    l.set_meta("base", 0.8)
    body.add_child(l)
    body.set_meta("glows", [shade])
    body.set_meta("bulbs", [l])
    body.set_meta("interact", "power")
    body.set_meta("label", "Lamp")
    set_power(body, true)

static func _setup_tv(body: StaticBody3D) -> void:
    var screen = glow_mesh(Vector3(1.2, 0.6, 0.05), Vector3(0, 0.25, 0), BLACK, Color(0.45, 0.65, 1.0), 1.6)
    body.add_child(screen)
    var l = OmniLight3D.new()
    l.position = Vector3(0, 0.25, 0.7)
    l.omni_range = 4.5
    l.light_energy = 0.6
    l.light_color = Color(0.55, 0.7, 1.0)
    l.set_meta("base", 0.6)
    body.add_child(l)
    body.set_meta("glows", [screen])
    body.set_meta("bulbs", [l])
    body.set_meta("interact", "power")
    body.set_meta("label", "TV")
    set_power(body, false)

static func _setup_fridge(body: StaticBody3D) -> void:
    var hinge = Node3D.new()
    hinge.name = "Hinge"
    hinge.position = Vector3(-0.38, 0, 0.355)
    var door = MeshInstance3D.new()
    door.mesh = _merged("fridge_door")
    door.material_override = _vertex_mat()
    door.position = Vector3(0.38, 0, 0)
    hinge.add_child(door)
    body.add_child(hinge)
    var contents = Node3D.new()
    contents.name = "Contents"
    body.add_child(contents)
    body.set_meta("interact", "fridge")
    set_fridge_open(body, false)

# A light or screen: one glowing box plus one light, switched with Use.
static func _setup_glow(body: StaticBody3D, g_size: Vector3, g_pos: Vector3, g_col: Color, emit: Color, g_energy: float, l_pos: Vector3, l_range: float, l_energy: float, l_col: Color, label: String, on: bool) -> void:
    var g = glow_mesh(g_size, g_pos, g_col, emit, g_energy)
    body.add_child(g)
    var l = OmniLight3D.new()
    l.position = l_pos
    l.omni_range = l_range
    l.light_energy = l_energy
    l.light_color = l_col
    l.set_meta("base", l_energy)
    body.add_child(l)
    body.set_meta("glows", [g])
    body.set_meta("bulbs", [l])
    body.set_meta("interact", "power")
    body.set_meta("label", label)
    set_power(body, on)

# ---- doors: build one into a door wall (or anywhere), then Use = open / close, Lock = lock / unlock ----
# A locked door stays shut. Employees open a closed door that is not locked (employee.gd).
const DOOR_W := 1.2
const DOOR_H := 2.2

# A pane of glass that fills the hole of a window wall: see-through, solid (nothing walks through it).
static func _make_glass() -> StaticBody3D:
    var body = StaticBody3D.new()
    var sz: Vector3 = SIZE["glass_window"]
    var pane = MeshInstance3D.new()
    var bm = BoxMesh.new()
    bm.size = sz
    pane.mesh = bm
    var gm = StandardMaterial3D.new()
    gm.albedo_color = Color(0.7, 0.88, 1.0, 0.28)
    gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    gm.roughness = 0.05
    gm.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
    pane.material_override = gm
    body.add_child(pane)
    var cs = CollisionShape3D.new()
    var bs = BoxShape3D.new()
    bs.size = sz
    cs.shape = bs
    body.add_child(cs)
    return body

static func _make_door() -> StaticBody3D:
    var body = StaticBody3D.new()
    var hinge = Node3D.new()
    hinge.name = "Hinge"
    hinge.position = Vector3(-DOOR_W * 0.5, 0, 0)
    var mi = MeshInstance3D.new()
    mi.mesh = _merged("door")
    mi.material_override = _vertex_mat()
    mi.position = Vector3(DOOR_W * 0.5, 0, 0)
    mi.scale = Vector3(DOOR_W / 1.0, DOOR_H / 2.1, 1.0)
    hinge.add_child(mi)
    var lamp = _mesh(Vector3(0.1, 0.1, 0.16), Vector3(DOOR_W - 0.22, 0.0, 0.0), Color(1.0, 0.1, 0.1))
    lamp.name = "LockLight"
    lamp.visible = false
    hinge.add_child(lamp)
    body.add_child(hinge)
    var cs = CollisionShape3D.new()
    cs.name = "Shape"
    var bs = BoxShape3D.new()
    bs.size = Vector3(DOOR_W, DOOR_H, 0.1)
    cs.shape = bs
    body.add_child(cs)
    body.set_meta("furn", "door")
    body.set_meta("interact", "door")
    body.set_meta("lockable", true)
    body.set_meta("open", false)
    body.set_meta("locked", false)
    body.set_meta("angle", 0.0)
    return body

# Swing the door to `a` radians around its hinge (the collision box swings with it).
static func set_door_angle(body: Node, a: float) -> void:
    if not is_instance_valid(body):
        return
    body.set_meta("angle", a)
    var hinge: Node3D = body.get_node_or_null("Hinge")
    var cs: CollisionShape3D = body.get_node_or_null("Shape")
    if hinge == null or cs == null:
        return
    hinge.rotation.y = a
    cs.position = hinge.position + Basis(Vector3.UP, a) * Vector3(DOOR_W * 0.5, 0, 0)
    cs.rotation.y = a

# Open or close. It swings away from whoever opens it (`from`, default: the camera).
static func set_door_open(body: Node, open: bool, animate: bool = true, from: Vector3 = Vector3(INF, INF, INF)) -> void:
    body.set_meta("open", open)
    var target = 0.0
    if open:
        var who = from
        if who.x == INF and body.is_inside_tree():
            var cam = body.get_viewport().get_camera_3d()
            who = cam.global_position if cam != null else body.global_position
        var side = 1.0
        if who.x != INF and body is Node3D:
            side = signf((body as Node3D).to_local(who).z)
            if side == 0.0:
                side = 1.0
        target = PI * 0.5 * side   # positive angle swings the free edge towards -Z (away from someone on the +Z side)
    var start = float(body.get_meta("angle", 0.0))
    if animate and body.is_inside_tree():
        var tw = body.create_tween()
        tw.tween_method(func(v): set_door_angle(body, v), start, target, 0.3)
    else:
        set_door_angle(body, target)

static func door_use(body: Node) -> String:
    if bool(body.get_meta("locked", false)):
        return "The door is locked"
    var o = not bool(body.get_meta("open", false))
    set_door_open(body, o, true)
    return "Door opened" if o else "Door closed"

static func door_lock(body: Node) -> String:
    if bool(body.get_meta("locked", false)):
        body.set_meta("locked", false)
        _lock_light(body, false)
        return "Door unlocked"
    if bool(body.get_meta("open", false)):
        return "Close the door first to lock it"
    body.set_meta("locked", true)
    _lock_light(body, true)
    return "Door locked"

static func _lock_light(body: Node, on: bool) -> void:
    var l = body.get_node_or_null("Hinge/LockLight")
    if l != null:
        l.visible = on

# Things you can sit on: "h" = height of the seat above the floor, "z" = where you sit along the piece
# (front is local +z, the back rest is at -z), "w" = how far you can slide sideways on a sofa / bench.
const SEAT := {
    "chair": {"h": 0.475, "z": 0.0, "w": 0.0}, "cafe_chair": {"h": 0.4, "z": 0.0, "w": 0.0},
    "office_chair": {"h": 0.47, "z": 0.0, "w": 0.0}, "bar_chair": {"h": 0.5, "z": 0.0, "w": 0.0},
    "bar_stool": {"h": 0.85, "z": 0.0, "w": 0.0}, "stool": {"h": 0.6, "z": 0.0, "w": 0.0},
    "lawn_chair": {"h": 0.28, "z": 0.0, "w": 0.0}, "kids_chair": {"h": 0.24, "z": 0.0, "w": 0.0},
    "armchair": {"h": 0.52, "z": 0.05, "w": 0.0}, "sofa": {"h": 0.52, "z": 0.05, "w": 0.6},
    "short_couch": {"h": 0.52, "z": 0.05, "w": 0.35}, "corner_sofa": {"h": 0.52, "z": -0.65, "w": 0.85},
    "bench": {"h": 0.36, "z": 0.0, "w": 0.6}, "small_bench": {"h": 0.45, "z": 0.0, "w": 0.2},
    "beanbag": {"h": 0.5, "z": 0.0, "w": 0.0},
}
# Things you can lie on: "eye" = height of your eyes above the floor when lying, "z" = where your head rests (pillow end is -z).
const BED := {
    "bed": {"eye": 0.62, "z": -0.6}, "queen_bed": {"eye": 0.68, "z": -0.65}, "bunk_bed": {"eye": 0.75, "z": -0.6},
}

static func make_piece(piece: String) -> StaticBody3D:
    if piece == "door":
        return _make_door()
    if piece == "glass_window":
        return _make_glass()
    var body = StaticBody3D.new()
    var size: Vector3 = SIZE[piece]
    if STRUCT.has(piece):
        var smi = MeshInstance3D.new()
        smi.mesh = _merge_parts(piece, STRUCT[piece])
        smi.material_override = _vertex_mat()
        body.add_child(smi)
        if RAMPS.has(piece):
            # one wedge: from floor level at the +z end up to the full height at the -z end
            var wcs = CollisionShape3D.new()
            var wsh = ConvexPolygonShape3D.new()
            var hx = size.x * 0.5
            var hy = size.y * 0.5
            var hz = size.z * 0.5
            wsh.points = PackedVector3Array([
                Vector3(-hx, -hy, hz), Vector3(hx, -hy, hz), Vector3(-hx, -hy, -hz),
                Vector3(hx, -hy, -hz), Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz)])
            wcs.shape = wsh
            body.add_child(wcs)
            return body
        for part in STRUCT[piece]:
            var scs = CollisionShape3D.new()
            var sbs = BoxShape3D.new()
            sbs.size = part[0]
            scs.shape = sbs
            scs.position = part[1]
            body.add_child(scs)
        return body
    if PARTS.has(piece):
        var mi = MeshInstance3D.new()
        mi.mesh = _merged(piece)
        mi.material_override = _glass_vertex_mat() if piece == "glass_table" else _vertex_mat()
        body.add_child(mi)
        body.set_meta("furn", piece)
        if SEAT.has(piece):
            body.set_meta("interact", "sit")
        elif BED.has(piece):
            body.set_meta("interact", "lie")
        if piece == "bed" or piece == "queen_bed" or piece == "bunk_bed":
            body.add_to_group("bed")
        elif piece == "lamp":
            _setup_lamp(body)
        elif piece == "tv_stand":
            _setup_tv(body)
        elif piece == "fridge":
            _setup_fridge(body)
        elif piece == "table_lamp":
            _setup_glow(body, Vector3(0.3, 0.2, 0.3), Vector3(0, 0.15, 0), Color(0.95, 0.85, 0.6), Color(1.0, 0.85, 0.55), 1.4, Vector3(0, 0.2, 0), 5.0, 0.7, Color(1.0, 0.85, 0.6), "Lamp", true)
        elif piece == "lantern":
            _setup_glow(body, Vector3(0.14, 0.24, 0.14), Vector3(0, 0, 0), Color(1.0, 0.85, 0.5), Color(1.0, 0.75, 0.35), 1.6, Vector3(0, 0, 0), 6.0, 0.8, Color(1.0, 0.8, 0.5), "Lantern", true)
        elif piece == "worklight":
            _setup_glow(body, Vector3(0.38, 0.24, 0.02), Vector3(0, 0.3, 0.07), Color(0.95, 0.95, 0.85), Color(1.0, 0.97, 0.85), 1.8, Vector3(0, 0.3, 0.5), 9.0, 1.2, Color(1.0, 0.97, 0.85), "Worklight", true)
        elif piece == "tv":
            _setup_glow(body, Vector3(0.82, 0.42, 0.02), Vector3(0, 0.05, 0.035), BLACK, Color(0.45, 0.65, 1.0), 1.6, Vector3(0, 0.05, 0.7), 4.5, 0.6, Color(0.55, 0.7, 1.0), "TV", false)
        elif piece == "box_tv":
            _setup_glow(body, Vector3(0.4, 0.32, 0.02), Vector3(0, 0.03, 0.255), BLACK, Color(0.45, 0.65, 1.0), 1.6, Vector3(0, 0.03, 0.7), 4.0, 0.5, Color(0.55, 0.7, 1.0), "TV", false)
        if PLANT_SLOTS.has(piece):
            body.set_meta("slots", PLANT_SLOTS[piece].size())
            body.set_meta("interact", "plant")
            body.add_to_group("plantable")
    else:
        var plain = _mesh(size, Vector3.ZERO, COLOR[piece])
        body.add_child(plain)
    var cs = CollisionShape3D.new()
    var bs = BoxShape3D.new()
    bs.size = size
    cs.shape = bs
    body.add_child(cs)
    # Flat rugs/mats: walk over them (own layer), but you can still aim at and grab them.
    if size.y < 0.05:
        body.collision_layer = 2
        body.collision_mask = 0
    return body
