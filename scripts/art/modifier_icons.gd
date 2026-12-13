# One drawn picture per match modifier, in the same style as the card icons. Local only.
extends RefCounted

const Art := preload("res://scripts/art/card_icons.gd")

const ICONS: Dictionary = {
	"gold_rush": """<path d="M6 56 L14 40 H30 L36 56 Z M30 56 L38 40 H52 L58 56 Z M18 40 L25 24 H41 L48 40 Z" fill="{gold}"/><path d="M12 8 V20 M6 14 H18 M52 10 V22 M46 16 H58"/>""",
	"low_gravity": """<circle cx="42" cy="22" r="16" fill="{steel}"/><circle cx="37" cy="17" r="4" fill="{paper}" stroke-width="2.5"/><circle cx="48" cy="27" r="3" fill="{paper}" stroke-width="2.5"/><path d="M18 58 V34 M10 42 L18 33 L26 42" stroke="{sky}" stroke-width="7"/>""",
	"tax_season": """<path d="M12 6 H46 V58 L40 53 L34 58 L28 53 L22 58 L17 53 L12 58 Z" fill="{paper}"/><circle cx="23" cy="21" r="5" fill="{red}"/><circle cx="36" cy="39" r="5" fill="{red}"/><path d="M39 17 L20 43" stroke-width="5"/><circle cx="50" cy="48" r="11" fill="{gold}"/>""",
	"sticky_streets": """<path d="M8 40 Q2 28 16 28 Q18 14 32 20 Q46 8 50 26 Q64 28 56 40 Q62 54 46 52 Q40 62 30 54 Q14 62 16 48 Q4 50 8 40 Z" fill="{violet}"/><circle cx="26" cy="34" r="5" fill="{paper}" stroke="none"/><circle cx="42" cy="42" r="3" fill="{paper}" stroke="none"/>""",
	"double_deeds": """<path d="M6 8 H36 V44 H6 Z" fill="{sky}"/><path d="M22 20 H56 V58 H22 Z" fill="{paper}"/><path d="M29 42 L39 32 L49 42 V50 H29 Z" fill="{mint}"/>""",
	"blackout": """<path d="M4 4 H60 V60 H4 Z" fill="{ink}"/><path d="M40 12 Q18 14 18 34 Q20 54 44 52 Q28 44 30 30 Q31 18 40 12 Z" fill="{gold}"/><circle cx="48" cy="20" r="2.5" fill="{paper}" stroke="none"/><circle cx="52" cy="36" r="2" fill="{paper}" stroke="none"/>""",
	"sugar_rush": """<path d="M20 32 L6 20 V44 Z M44 32 L58 20 V44 Z" fill="{sky}"/><circle cx="32" cy="32" r="15" fill="{pink}"/><path d="M22 28 Q32 20 40 30 M24 40 Q34 34 44 38" stroke="{paper}" stroke-width="4"/><path d="M10 54 H26 M18 60 H40"/>""",
	"ice_rink": """<path d="M10 10 H28 V34 Q52 34 54 46 H10 Z" fill="{paper}"/><path d="M16 46 V54 M44 46 V54"/><path d="M6 56 H54 Q60 56 60 50" stroke="{sky}" stroke-width="6"/>""",
	"butterfingers": """<path d="M12 6 H40 L46 30 H6 Z" fill="{tan}"/><path d="M8 44 H24 V54 H8 Z M28 36 H44 V46 H28 Z M40 50 H56 V60 H40 Z" fill="{mint}"/><path d="M50 8 V24 M56 14 V30"/>""",
	"rubber_arms": """<path d="M4 46 Q14 24 24 40 Q32 54 40 34" stroke="{tan}" stroke-width="9"/><path d="M36 14 H52 Q60 14 60 26 Q60 40 48 40 H36 Z" fill="{red}"/><path d="M36 24 H26 Q26 34 36 32" fill="{red}"/>""",
	"card_frenzy": """<g transform="rotate(-24 20 40)"><path d="M10 18 H32 V52 H10 Z" fill="{sky}"/></g><g transform="rotate(24 44 40)"><path d="M32 18 H54 V52 H32 Z" fill="{pink}"/></g><path d="M20 10 H44 V48 H20 Z" fill="{paper}"/><path d="M35 16 L25 31 H33 L28 43 L40 26 H32 Z" fill="{gold}"/>""",
	"boom_town": """<path d="M6 58 V32 H22 V58 Z" fill="{sky}"/><path d="M22 58 V14 H42 V58 Z" fill="{mint}"/><path d="M42 58 V26 H58 V58 Z" fill="{gold}"/><path d="M28 22 H36 M28 32 H36 M28 42 H36" stroke-width="3"/><path d="M50 18 V4 M44 10 L50 4 L56 10" stroke="{red}"/>""",
}


static func icon(id: String) -> Texture2D:
	var key: String = "mod:" + id
	if not Art._cache.has(key):
		Art._cache[key] = Art._raster(64, ICONS.get(id, Art.ICONS["star"]), Tokens.ALARM_RED, Art.ICON_SCALE)
	return Art._cache[key]
