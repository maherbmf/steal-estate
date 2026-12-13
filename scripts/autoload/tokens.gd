# Feel and look tokens (spec 12.2). Colours live here; motion, sound and rumble tokens arrive in task 3.1.
# Constants only, so it is a class rather than an autoload node.
class_name Tokens
extends RefCounted

const VAULT_NAVY: Color = Color("0b132b")
const INK: Color = Color("14213d")
const LOOT_GOLD: Color = Color("ffc733")
const ALARM_RED: Color = Color("ff4d3d")
const CASH_MINT: Color = Color("2ec4a6")
const GADGET_VIOLET: Color = Color("7b61ff")
const PAPER: Color = Color("fff6e0")

const GREY_FLOOR: Color = Color("8a8f98")
const GREY_BLOCK: Color = Color("b9bec7")

const PINK: Color = Color("ff9ec4")
const STEEL: Color = Color("8fa3bf")
const SKY: Color = Color("8fc7ee")
const RUSH_SKY: Color = Color("e08a6b")
const WATER: Color = Color(0.18, 0.5, 0.75, 0.6)
const SMOKE: Color = Color(0.75, 0.75, 0.8, 0.75)

## Player colours, always shown with the matching symbol (spec 10.1).
const PLAYER_COLORS: Array[Color] = [Color("ff4d3d"), Color("2f6fed"), Color("2ec4a6"),
		Color("ffc733"), Color("7b61ff"), Color("ffffff")]
const PLAYER_SYMBOLS: Array[String] = ["●", "▲", "■", "◆", "★", "✚"]
const CARD_TYPE_COLORS: Dictionary = {"property": Color("2ec4a6"), "money": Color("2ec4a6"),
		"income": Color("ffc733"), "upgrade": Color("ffc733"), "utility": Color("2ec4a6"),
		"heist": Color("ff4d3d"), "defense": Color("7b61ff"), "gadget": Color("7b61ff")}

const LABEL_PIXEL_SIZE: float = 0.013
