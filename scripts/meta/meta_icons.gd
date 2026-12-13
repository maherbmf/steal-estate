# Pictures for the profile and collection screens: cosmetic tiles, lock and pack marks.
# Same drawing style as card_icons.gd (64x64 SVG). Preload by path.
extends RefCounted

const Art := preload("res://scripts/art/card_icons.gd")
const Profile := preload("res://scripts/meta/profile.gd")

const SHAPES: Dictionary = {
	"none": """<circle cx="32" cy="32" r="22"/><path d="M16 48 L48 16" stroke-width="6"/>""",
	"lock": """<path d="M20 30 V20 Q20 8 32 8 Q44 8 44 20 V30"/><path d="M12 28 H52 V56 H12 Z" fill="{gold}"/><circle cx="32" cy="42" r="4" fill="{ink}"/>""",
	"pack": """<path d="M8 20 L32 8 L56 20 V46 L32 58 L8 46 Z" fill="{tan}"/><path d="M8 20 L32 32 L56 20 M32 32 V58"/><path d="M20 14 L44 26 V36" stroke="{red}" stroke-width="5"/>""",
	"skin": """<circle cx="32" cy="34" r="23" fill="{accent}"/><path d="M19 27 Q22 19 30 17" stroke="{paper}" stroke-width="6"/>""",
	"hat": """<path d="M20 42 V14 H44 V42 Z" fill="{accent}"/><path d="M8 42 H56 V52 H8 Z" fill="{accent}"/>""",
	"hat_cap": """<path d="M12 42 Q12 16 34 16 Q50 16 50 42 Z" fill="{accent}"/><path d="M34 34 H60 V44 H12 V40" fill="{accent}"/>""",
	"hat_crown": """<path d="M8 50 L10 18 L22 32 L32 10 L42 32 L54 18 L56 50 Z" fill="{accent}"/>""",
	"hat_party": """<path d="M32 10 L50 56 H14 Z" fill="{accent}"/><circle cx="32" cy="9" r="6" fill="{gold}"/>""",
	"hat_halo": """<ellipse cx="32" cy="24" rx="24" ry="10" stroke="{accent}" stroke-width="7"/><circle cx="32" cy="48" r="10" fill="{paper}"/>""",
	"hat_cowboy": """<path d="M20 40 Q20 12 32 20 Q44 12 44 40 Z" fill="{accent}"/><path d="M4 36 Q14 52 32 50 Q50 52 60 36 Q52 44 32 42 Q12 44 4 36 Z" fill="{accent}"/>""",
	"hat_chef": """<path d="M18 40 Q6 36 10 24 Q14 14 24 18 Q32 6 42 18 Q54 14 56 26 Q56 38 46 40 V54 H18 Z" fill="{accent}"/>""",
	"flag": """<path d="M14 8 V60"/><path d="M14 10 H54 V44 H14 Z" fill="{accent}"/>""",
	"flag_stripes": """<path d="M14 8 V60"/><path d="M14 10 H54 V44 H14 Z" fill="{accent}"/><path d="M14 21 H54 M14 33 H54" stroke="{red}" stroke-width="6"/>""",
	"flag_checker": """<path d="M14 8 V60"/><path d="M14 10 H54 V44 H14 Z" fill="{paper}"/><path d="M14 10 H27 V27 H14 Z M40 10 H54 V27 H40 Z M27 27 H40 V44 H27 Z" fill="{accent}"/>""",
	"flag_star": """<path d="M14 8 V60"/><path d="M14 10 H54 V44 H14 Z" fill="{sky}"/><path d="M34 15 L38 24 L48 24 L40 30 L43 40 L34 34 L25 40 L28 30 L20 24 L30 24 Z" fill="{accent}" stroke-width="2"/>""",
	"flag_tails": """<path d="M14 8 V60"/><path d="M14 10 H56 L44 27 L56 44 H14 Z" fill="{accent}"/>""",
	"flag_fringe": """<path d="M14 8 V60"/><path d="M14 10 H54 V38 H14 Z" fill="{sky}"/><path d="M19 39 V50 M27 39 V50 M35 39 V50 M43 39 V50 M51 39 V50" stroke="{accent}" stroke-width="5"/>""",
	"vault": """<path d="M10 10 H54 V54 H10 Z" fill="{steel}"/><circle cx="32" cy="32" r="12" fill="{accent}"/><path d="M32 22 V42 M22 32 H42 M16 54 V60 M48 54 V60"/>""",
	"vault_coins": """<ellipse cx="22" cy="50" rx="14" ry="6" fill="{accent}"/><ellipse cx="22" cy="41" rx="14" ry="6" fill="{accent}"/><ellipse cx="22" cy="32" rx="14" ry="6" fill="{accent}"/><ellipse cx="44" cy="50" rx="14" ry="6" fill="{accent}"/>""",
	"vault_lamps": """<path d="M32 26 V58 M22 58 H42"/><circle cx="32" cy="18" r="12" fill="{accent}"/>""",
	"vault_neon": """<ellipse cx="32" cy="42" rx="26" ry="14" stroke="{accent}" stroke-width="8"/><path d="M22 10 H42 V40 H22 Z" fill="{steel}"/>""",
	"vault_garden": """<circle cx="32" cy="38" r="20" fill="{accent}"/><circle cx="26" cy="30" r="6" fill="{pink}"/><circle cx="42" cy="40" r="6" fill="{pink}"/>""",
	"vault_cones": """<path d="M32 8 L46 52 H18 Z" fill="{accent}"/><path d="M26 30 H38" stroke="{paper}" stroke-width="7"/><path d="M10 52 H54 V59 H10 Z" fill="{ink}"/>""",
	"effect": """<path d="M32 6 L38 24 L58 24 L42 36 L48 56 L32 44 L16 56 L22 36 L6 24 L26 24 Z" fill="{accent}"/>""",
	"effect_hearts": """<path d="M32 56 Q4 36 10 20 Q18 6 32 20 Q46 6 54 20 Q60 36 32 56 Z" fill="{accent}"/>""",
	"effect_fireworks": """<path d="M32 6 V20 M32 44 V58 M6 32 H20 M44 32 H58 M14 14 L24 24 M40 40 L50 50 M50 14 L40 24 M24 40 L14 50" stroke="{accent}" stroke-width="6"/>""",
	"effect_bubbles": """<circle cx="24" cy="40" r="17" fill="{accent}"/><circle cx="45" cy="22" r="11" fill="{accent}"/><circle cx="49" cy="49" r="7" fill="{accent}"/>""",
}

static var _cache: Dictionary = {}


static func shape(name: String, accent: Color = Tokens.LOOT_GOLD) -> Texture2D:
	var key: String = name + accent.to_html()
	if not _cache.has(key):
		_cache[key] = Art._raster(64, str(SHAPES.get(name, SHAPES["none"])), accent, Art.ICON_SCALE)
	return _cache[key]


## The tile picture of a cosmetic: its own shape, or its slot's, in its colour.
static func cosmetic(id: String) -> Texture2D:
	var entry: Dictionary = Profile.cosmetics()[id]
	return shape(id if SHAPES.has(id) else str(entry["slot"]), Color(str(entry["color"])))


static func achievement(id: String) -> Texture2D:
	for entry: Dictionary in Profile.achievements():
		if entry["id"] == id:
			return Art.medal(str(entry["icon"]))
	return Art.medal("star")
