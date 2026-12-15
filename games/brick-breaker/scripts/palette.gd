extends RefCounted

const NIGHT := Color("#0d1c38")
const FIELD := Color("#16305c")
const INK := Color("#050d20")
const PAPER := Color("#e9e2c8")
const PERI := Color("#5e70cc")
const TEAL := Color("#4aa596")
const VIOLET := Color("#a06ee0")
const PADDLE := Color("#bd8dfc")
const SHADOW_OFFSET := Vector2(3, 3)
const BRICK_TIERS := [
	{"hp": 1, "fill": PERI, "points": 100},
	{"hp": 2, "fill": TEAL, "points": 200},
	{"hp": 3, "fill": VIOLET, "points": 300},
]
