# Feel and look tokens (spec 12.2). Every colour of the interface and the effects comes from here.
# Constants only, so it is a class rather than an autoload node.
class_name Tokens
extends RefCounted

# The interface is property paperwork: paper, ink and one red.
const PAPER: Color = Color("f3ead6")
const PAPER_OLD: Color = Color("e2d5b8")
const INK: Color = Color("1f2a44")
## Second-rank text on paper (6:1) and thin rules.
const INK_SOFT: Color = Color("565c6b")
const ALARM_RED: Color = Color("c22a22")
const LEDGER_GREEN: Color = Color("23694a")
const NIGHT: Color = Color("0c0916")

# Effects in the town.
const LOOT_GOLD: Color = Color("f2b23a")
const CASH_MINT: Color = Color("3fa27f")
const GADGET_VIOLET: Color = Color("7d62d8")
const PINK: Color = Color("d8688f")
const STEEL: Color = Color("7c8798")
const SKY: Color = Color("6d9cc4")

## Player colours, always shown with the matching symbol (spec 10.1).
const PLAYER_COLORS: Array[Color] = [Color("e5382e"), Color("2f7df0"), Color("17a589"),
		Color("f2a91d"), Color("8a5cf0"), Color("f1ece0")]
const PLAYER_SYMBOLS: Array[String] = ["●", "▲", "■", "◆", "★", "✚"]


## A player's colour as ink: white on white paper would be gone.
static func on_paper(color: Color) -> Color:
	return color if color.get_luminance() < 0.75 else INK_SOFT
