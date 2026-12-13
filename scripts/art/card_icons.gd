# Every 2D picture in the game as SVG text written here (spec 10.5): card icons, character
# portraits, player symbols and street marks. Rasterised on first use and cached. Local only.
extends RefCounted

## Pixels per SVG unit times this is the raster size; icons are 64 units, portraits 128.
const ICON_SCALE: float = 3.0
const PORTRAIT_SCALE: float = 2.0

## The inside of each 64x64 icon. {name} is replaced by a palette colour.
const ICONS: Dictionary = {
	"mouse_right": """<rect x="14" y="4" width="36" height="56" rx="18" fill="{paper}"/><path d="M32 4 Q50 4 50 24 H32 Z" fill="{red}"/><path d="M14 24 H50 M32 4 V24"/>""",
	"crosshair": """<circle cx="32" cy="32" r="20" fill="{paper}"/><path d="M32 3 V20 M32 44 V61 M3 32 H20 M44 32 H61"/><circle cx="32" cy="32" r="4" fill="{red}"/>""",
	"gun_oinkers": """<circle cx="22" cy="34" r="19" fill="{red}"/><circle cx="17" cy="34" r="3" fill="{ink}"/><circle cx="28" cy="34" r="3" fill="{ink}"/><circle cx="47" cy="22" r="7" fill="{gold}"/><circle cx="55" cy="36" r="6" fill="{gold}"/><circle cx="46" cy="48" r="5" fill="{gold}"/>""",
	"gun_vaultie": """<rect x="4" y="14" width="32" height="36" rx="5" fill="{paper}"/><circle cx="20" cy="32" r="8" fill="{gold}"/><rect x="34" y="23" width="26" height="18" rx="4" fill="{sky}"/>""",
	"gun_sackett": """<path d="M20 24 Q6 40 14 52 Q24 62 36 52 Q44 40 30 24 Z" fill="{gold}"/><path d="M18 16 L25 24 L32 16 Z" fill="{gold}"/><path d="M38 18 Q52 10 58 30" fill="none"/><path d="M52 26 L58 31 L61 23" fill="none"/>""",
	"gun_ching": """<rect x="6" y="28" width="28" height="18" rx="3" fill="{red}"/><rect x="32" y="31" width="28" height="7" rx="2" fill="{paper}"/><path d="M12 46 L10 58 H22 L24 46 Z" fill="{gold}"/><path d="M14 28 V10 H28 V28" fill="{paper}"/><path d="M18 16 H24 M18 22 H24"/>""",
	"neon_sign": """<path d="M30 8 V16 M34 8 V16"/><path d="M8 16 H56 V46 H8 Z" fill="{ink}"/><path d="M19 37 L26 23 L32 37 L38 23 L45 37" stroke="{pink}" stroke-width="5"/><path d="M20 46 V58 M44 46 V58"/>""",
	"double_lock": """<path d="M13 30 V20 Q13 8 24 8 Q35 8 35 20 V30"/><path d="M7 28 H40 V52 H7 Z" fill="{gold}"/><path d="M37 38 V32 Q37 24 45 24 Q53 24 53 32 V38"/><path d="M31 37 H59 V58 H31 Z" fill="{steel}"/><circle cx="45" cy="47" r="3" fill="{ink}"/>""",
	"sticky_step": """<path d="M6 56 V42 H22 V28 H38 V14 H58 V56 Z" fill="{steel}"/><path d="M36 14 Q48 6 60 14 Q62 26 55 22 Q52 34 47 22 Q40 28 36 14 Z" fill="{violet}"/>""",
	"court_order": """<path d="M12 6 H44 L52 14 V58 H12 Z" fill="{paper}"/><path d="M20 20 H42 M20 28 H42 M20 36 H30" stroke-width="3"/><circle cx="40" cy="45" r="10" fill="{red}"/><path d="M35 53 L33 62 L40 58 L47 62 L45 53" fill="{red}" stroke-width="3"/>""",
	"loophole": """<path d="M32 6 L56 16 Q56 46 32 58 Q8 46 8 16 Z" fill="{mint}"/><circle cx="32" cy="29" r="11" fill="{paper}"/><circle cx="32" cy="29" r="4" fill="{ink}"/><path d="M39 36 L49 48"/>""",
	"slip_away": """<path d="M14 50 Q8 40 22 36 L34 16 Q40 10 46 16 L52 24 Q58 34 46 36 L30 50 Q22 58 14 50 Z" fill="{sky}"/><path d="M6 16 H20 M4 26 H16 M40 52 H58 M46 44 H60"/>""",
	"air_horn": """<path d="M10 28 H26 L48 10 V54 L26 40 H10 Z" fill="{red}"/><path d="M14 40 V58 H26 V40" fill="{steel}"/><path d="M54 20 L60 16 M55 32 H62 M54 44 L60 48"/>""",
	"sticky_fingers": """<path d="M14 58 V30 Q14 24 19 24 Q23 24 23 30 V14 Q23 8 28 8 Q33 8 33 14 V30 V12 Q33 7 38 7 Q43 7 43 12 V32 V18 Q43 13 48 13 Q53 13 53 18 V42 Q52 58 36 58 Z" fill="{tan}"/><circle cx="34" cy="44" r="9" fill="{gold}"/>""",
	"stethoscope": """<path d="M14 8 V26 Q14 40 26 40 Q38 40 38 26 V8" stroke-width="6"/><path d="M26 40 Q26 56 40 56 Q50 56 50 44" stroke-width="5"/><circle cx="50" cy="35" r="9" fill="{steel}"/><circle cx="50" cy="35" r="3" fill="{ink}"/>""",
	"soft_shoes": """<path d="M6 46 V30 L22 30 Q28 40 42 40 Q58 40 58 48 V52 H6 Z" fill="{violet}"/><path d="M6 52 H58 V57 H6 Z" fill="{paper}"/><path d="M40 10 H54 L40 24 H54" stroke-width="3"/>""",
	"buyout": """<path d="M6 30 L22 16 L38 30 V54 H6 Z" fill="{sky}"/><path d="M17 54 V42 H27 V54" fill="{paper}"/><circle cx="45" cy="20" r="14" fill="{gold}"/><path d="M45 12 V28 M39 17 H51 M39 23 H51" stroke-width="3"/>""",
	"condemned": """<path d="M8 26 L32 6 L56 26 V58 H8 Z" fill="{tan}"/><path d="M12 30 L52 54 M52 30 L12 54" stroke="{red}" stroke-width="8"/>""",
	"open_title": """<path d="M10 14 Q10 8 16 8 H50 V50 Q50 56 44 56 H10 Z" fill="{paper}"/><path d="M22 24 Q22 17 30 17 Q38 17 38 24 Q38 30 30 32 V38" stroke-width="5"/><circle cx="30" cy="47" r="3" fill="{ink}"/>""",
	"quick_sale": """<path d="M30 40 V60"/><path d="M8 10 H52 V40 H8 Z" fill="{paper}"/><path d="M14 18 H46" stroke="{red}" stroke-width="6"/><circle cx="30" cy="30" r="7" fill="{gold}"/>""",
	"clean_slate": """<path d="M18 18 H46 V46 H18 Z" fill="{paper}"/><path d="M10 30 Q10 6 34 6 H44 M38 0 L46 7 L37 13" stroke="{leaf}" stroke-width="5"/><path d="M54 34 Q54 58 30 58 H20 M26 64 L18 57 L27 51" stroke="{sky}" stroke-width="5"/>""",
	"early_rent": """<path d="M8 14 H48 V52 H8 Z" fill="{paper}"/><path d="M8 14 H48 V24 H8 Z" fill="{red}"/><path d="M18 8 V18 M38 8 V18"/><path d="M44 30 L32 46 H42 L36 62 L58 40 H47 L54 30 Z" fill="{gold}"/>""",
	"block_party": """<path d="M6 12 Q32 26 58 12"/><path d="M12 15 L18 30 L24 19 Z" fill="{red}"/><path d="M27 20 L32 35 L38 20 Z" fill="{gold}"/><path d="M41 19 L47 30 L53 15 Z" fill="{sky}"/><path d="M10 58 V44 L20 36 L30 44 V58 Z M34 58 V44 L44 36 L54 44 V58 Z" fill="{mint}"/>""",
	"courier": """<path d="M6 18 H50 V48 H6 Z" fill="{paper}"/><path d="M6 18 L28 36 L50 18"/><path d="M36 50 H60 M52 42 L60 50 L52 58" stroke="{leaf}" stroke-width="6"/>""",
	"mail_redirect": """<path d="M10 30 Q10 14 26 14 H44 Q56 14 56 30 V44 H10 Z" fill="{sky}"/><path d="M22 44 V60 H32 V44" fill="{tan}"/><path d="M40 26 V6 H54 V14 H40" fill="{red}"/><path d="M16 30 H30"/>""",
	"cab_home": """<path d="M6 44 V34 L14 32 L20 20 H44 L50 32 L58 34 V44 Z" fill="{gold}"/><path d="M22 24 H42 L46 32 H18 Z" fill="{sky}"/><path d="M26 12 H38 V20 H26 Z" fill="{paper}"/><circle cx="18" cy="46" r="7" fill="{steel}"/><circle cx="46" cy="46" r="7" fill="{steel}"/>""",
	"tow_line": """<path d="M6 10 Q40 10 40 34" stroke="{gd}" stroke-width="6"/><path d="M40 32 V46 Q40 58 30 58 Q20 58 20 46" stroke-width="7"/><circle cx="40" cy="30" r="6" fill="{red}"/>""",
	"marbles": """<circle cx="20" cy="40" r="14" fill="{sky}"/><circle cx="44" cy="44" r="12" fill="{pink}"/><circle cx="36" cy="19" r="11" fill="{gold}"/><circle cx="15" cy="35" r="3" fill="{paper}" stroke="none"/><circle cx="32" cy="15" r="3" fill="{paper}" stroke="none"/>""",
	"cash_magnet": """<path d="M10 8 H24 V32 Q24 40 32 40 Q40 40 40 32 V8 H54 V32 Q54 56 32 56 Q10 56 10 32 Z" fill="{red}"/><path d="M10 8 H24 V20 H10 Z M40 8 H54 V20 H40 Z" fill="{steel}"/>""",
	"deed": """<path d="M12 30 V55 H52 V30" fill="{paper}"/>
		<path d="M5 32 L32 8 L59 32 Z" fill="{accent}"/>
		<path d="M41 13 H49 V23" fill="{accent}"/>
		<path d="M26 55 V40 H38 V55" fill="{gold}"/>
		<path d="M16 37 H22 V44 H16 Z M42 37 H48 V44 H42 Z" fill="{sky}" stroke-width="2.5"/>""",
	"cash_bundle": """<g transform="rotate(-10 32 32)">
		<path d="M7 30 H55 V52 H7 Z" fill="{mint}"/>
		<path d="M9 21 H57 V43 H9 Z" fill="{mint}"/>
		<path d="M7 13 H55 V37 H7 Z" fill="{leaf}"/>
		<circle cx="31" cy="25" r="8" fill="{paper}"/>
		<path d="M41 13 H49 V52 H41 Z" fill="{gold}"/></g>""",
	"penthouse": """<path d="M17 26 H47 V57 H17 Z" fill="{sky}"/>
		<path d="M23 32 H29 V39 H23 Z M35 32 H41 V39 H35 Z M23 44 H29 V51 H23 Z M35 44 H41 V51 H35 Z"
			fill="{paper}" stroke-width="2.5"/>
		<path d="M15 24 L13 6 L23 14 L32 4 L41 14 L51 6 L49 24 Z" fill="{gold}"/>""",
	"payday": """<g transform="rotate(-18 24 36)"><path d="M11 14 H37 V53 H11 Z" fill="{sky}"/></g>
		<g transform="rotate(12 40 36)"><path d="M26 12 H54 V54 H26 Z" fill="{paper}"/>
		<circle cx="40" cy="33" r="9" fill="{gold}"/><path d="M40 28 V38 M35 33 H45" stroke-width="3"/></g>""",
	"toll_booth": """<path d="M9 24 H23 V57 H9 Z" fill="{gold}"/>
		<path d="M6 24 L16 14 L26 24 Z" fill="{red}"/>
		<path d="M12 31 H20 V39 H12 Z" fill="{sky}" stroke-width="2.5"/>
		<g transform="rotate(-14 21 46)"><path d="M21 41 H60 V50 H21 Z" fill="{paper}"/>
		<path d="M27 41 H35 L31 50 H23 Z M43 41 H51 L47 50 H39 Z" fill="{red}" stroke-width="2"/></g>
		<circle cx="21" cy="46" r="4" fill="{steel}"/>""",
	"rent_hike": """<path d="M32 5 L55 31 H42 V46 H22 V31 H9 Z" fill="{gold}"/>
		<path d="M18 51 H46 V59 H18 Z" fill="{mint}"/>
		<path d="M27 30 L32 24 L37 30" fill="none" stroke="{paper}"/>""",
	"collector": """<path d="M16 25 L10 17 M48 25 L54 17" fill="none"/>
		<ellipse cx="11" cy="14" rx="9" ry="4" fill="{paper}"/>
		<ellipse cx="53" cy="14" rx="9" ry="4" fill="{paper}"/>
		<path d="M14 30 Q14 20 32 20 Q50 20 50 30 Q50 41 32 41 Q14 41 14 30 Z" fill="{steel}"/>
		<circle cx="32" cy="30" r="6.5" fill="{red}"/>
		<circle cx="30" cy="28" r="2" fill="{paper}" stroke="none"/>
		<path d="M32 41 V46" fill="none"/>
		<path d="M26 47 H38 L43 55 Q42 60 32 60 Q22 60 21 55 Z" fill="{gold}"/>""",
	"tax_day": """<g fill="{gold}">
		<path d="M10 46 V53 C10 58 20 60 30 60 C40 60 50 58 50 53 V46"/>
		<ellipse cx="30" cy="46" rx="20" ry="7"/>
		<path d="M10 36 V43 C10 48 20 50 30 50 C40 50 50 48 50 43 V36" />
		<ellipse cx="30" cy="36" rx="20" ry="7"/>
		<g transform="rotate(-18 36 20)"><ellipse cx="36" cy="18" rx="17" ry="12"/></g></g>
		<path d="M36 11 V26 M41 14 Q32 11 32 16 Q32 19 36 19 Q41 19 40 23 Q38 26 31 23" fill="none" stroke-width="3"/>""",
	"crowbar": """<path d="M10 56 L42 22 Q50 13 56 19 L58 29" fill="none" stroke-width="14" stroke-linecap="butt"/>
		<path d="M11 55 L42 22 Q50 13 56 19 L57.6 27" fill="none" stroke="{steel}" stroke-width="6" stroke-linecap="butt"/>
		<path d="M16 50 L30 35" stroke="{red}" stroke-width="7" stroke-linecap="butt"/>
		<path d="M51 27 L57 24 L58 31 L64 28 L62 42 L54 40 Z" fill="{steel}" stroke-width="3.5"/>
		<path d="M5 61 L8 49 L18 58 Z" fill="{steel}" stroke-width="3.5"/>
		<path d="M8 18 L16 22 M17 8 L21 17 M6 31 L14 32" fill="none" stroke-width="3.5"/>""",
	"big_job": """<path d="M7 8 H57 V54 H7 Z" fill="{steel}"/>
		<path d="M13 14 H51 V48 H13 Z" fill="{sd}"/>
		<path d="M13 54 V60 H21 V54 M43 54 V60 H51 V54" fill="{sd}"/>
		<circle cx="29" cy="31" r="12" fill="{paper}"/>
		<path d="M29 19 V23 M29 39 V43 M17 31 H21 M37 31 H41" stroke-width="2.5"/>
		<path d="M29 31 L35 24" stroke="{red}" stroke-width="4"/>
		<circle cx="29" cy="31" r="3" fill="{ink}"/>
		<path d="M46 25 V37" stroke="{gold}" stroke-width="5"/>""",
	"swap_meet": """<path d="M9 16 H40 V8 L58 21 L40 34 V26 H9 Z" fill="{mint}"/>
		<path d="M55 38 H24 V30 L6 43 L24 56 V48 H55 Z" fill="{gold}"/>""",
	"stun_dart": """<path d="M20 44 L44 20" stroke-width="12"/>
		<path d="M20 44 L44 20" stroke="{violet}" stroke-width="5"/>
		<path d="M40 14 L60 4 L50 24 Z" fill="{steel}"/>
		<path d="M24 40 L8 38 L4 50 L17 47 Z M24 40 L26 56 L14 60 L17 47 Z" fill="{red}"/>
		<path d="M50 36 L58 40 M46 44 L50 52" fill="none" stroke-width="3.5"/>""",
	"alarm": """<path d="M13 46 Q18 42 18 30 Q18 12 32 12 Q46 12 46 30 Q46 42 51 46 Z" fill="{gold}"/>
		<circle cx="32" cy="10" r="4" fill="{gold}"/>
		<path d="M24 52 Q32 62 40 52 Z" fill="{red}"/>
		<path d="M10 46 H54 V52 H10 Z" fill="{gold}"/>
		<path d="M8 17 Q3 26 7 35 M56 17 Q61 26 57 35" fill="none" stroke-width="3.5"/>
		<path d="M24 26 Q25 19 30 18" fill="none" stroke="{paper}"/>""",
	"glue_trap": """<path d="M7 47 Q4 37 17 39 Q18 29 30 34 Q38 24 46 35 Q62 34 58 46 Q62 57 46 55 Q36 62 26 55 Q9 60 7 47 Z"
			fill="{leaf}"/>
		<circle cx="23" cy="20" r="6" fill="{leaf}"/><circle cx="43" cy="13" r="4" fill="{leaf}"/>
		<circle cx="25" cy="46" r="3.5" fill="{paper}" stroke="none"/>
		<circle cx="42" cy="44" r="6" fill="{mint}" stroke-width="2.5"/>""",
	"smoke_bomb": """<circle cx="25" cy="43" r="17" fill="{violet}"/>
		<path d="M30 25 L40 30 L36 37 L27 31 Z" fill="{steel}"/>
		<path d="M36 28 Q40 20 46 24" fill="none"/>
		<circle cx="19" cy="38" r="4.5" fill="{paper}" stroke="none"/>
		<path d="M44 34 Q33 31 37 22 Q33 9 46 10 Q52 2 58 11 Q66 16 58 24 Q62 35 50 33 Q48 36 44 34 Z" fill="{paper}"/>""",
	"grapple": """<path d="M8 58 Q4 40 20 40 Q34 40 30 32 L38 24" fill="none" stroke-width="9"/>
		<path d="M8 58 Q4 40 20 40 Q34 40 30 32 L38 24" fill="none" stroke="{gold}" stroke-width="3"/>
		<path d="M34 19 L43 28 L50 21 L41 12 Z" fill="{violet}"/>
		<path d="M44 16 Q42 5 29 7 L35 11 M47 18 Q58 20 56 33 L52 27 M46 17 Q57 6 58 7"
			fill="none" stroke-width="5"/>""",
	"coin": """<circle cx="32" cy="32" r="26" fill="{gold}"/><circle cx="32" cy="32" r="17" fill="none" stroke="{gd}"/>
		<path d="M32 22 V42" stroke="{gd}" stroke-width="6"/>""",
	"crown": """<path d="M9 50 L5 14 L20 28 L32 8 L44 28 L59 14 L55 50 Z" fill="{gold}"/>
		<path d="M9 50 H55 V58 H9 Z" fill="{gold}"/>""",
	"bell": """<path d="M13 46 Q18 42 18 28 Q18 12 32 12 Q46 12 46 28 Q46 42 51 46 Z" fill="{red}"/>
		<circle cx="32" cy="52" r="6" fill="{red}"/>""",
	"vault": """<path d="M6 26 L32 6 L58 26 Z" fill="{gold}"/>
		<path d="M10 26 H54 V58 H10 Z" fill="{paper}"/><circle cx="32" cy="42" r="10" fill="{steel}"/>
		<path d="M32 32 V52 M22 42 H42" stroke-width="3"/>""",
	"star": """<path d="M32 5 L40 23 L60 25 L45 39 L49 59 L32 49 L15 59 L19 39 L4 25 L24 23 Z" fill="{gold}"/>""",
	"door": """<path d="M13 58 V8 H51 V58" fill="{paper}"/><path d="M19 58 V14 H45 V58 Z" fill="{gold}"/><circle cx="39" cy="37" r="3.5" fill="{ink}"/><path d="M6 58 H58"/>""",
	"walk": """<circle cx="39" cy="11" r="8" fill="{gold}"/><path d="M36 22 L28 39 L41 46 L38 59 M28 39 L20 52 L9 54 M35 25 L47 33 L56 30 M35 24 L21 24 L16 33" stroke-width="8"/>""",
	"flag": """<path d="M14 6 V59" stroke-width="7"/><path d="M17 9 Q30 2 38 9 Q46 16 56 10 V36 Q46 42 38 35 Q30 28 17 35 Z" fill="{accent}"/>""",
	"street3": """<path d="M3 34 V56 H21 V34 M22 34 V56 H42 V34 M43 34 V56 H61 V34" fill="{paper}"/><path d="M2 35 L12 20 L22 35 Z" fill="{accent}"/><path d="M21 35 L32 12 L43 35 Z" fill="{accent}"/><path d="M42 35 L52 20 L62 35 Z" fill="{accent}"/><path d="M28 56 V44 H36 V56" fill="{gold}" stroke-width="3"/>""",
	"rival": """<circle cx="32" cy="32" r="26" fill="{red}"/><path d="M7 26 Q20 18 32 24 Q44 18 57 26 Q56 40 44 38 L32 33 L20 38 Q8 40 7 26 Z" fill="{ink}"/><circle cx="21" cy="29" r="4" fill="{paper}" stroke="none"/><circle cx="43" cy="29" r="4" fill="{paper}" stroke="none"/><path d="M24 48 Q34 52 42 45" fill="none"/>""",
	"hourglass": """<path d="M14 7 H50 M14 57 H50" stroke-width="7"/><path d="M18 9 Q18 26 29 32 Q18 38 18 55 H46 Q46 38 35 32 Q46 26 46 9 Z" fill="{paper}"/><path d="M23 18 H41 L32 29 Z M22 54 L32 41 L42 54 Z" fill="{gold}" stroke-width="2.5"/>""",
	"no": """<circle cx="32" cy="32" r="26" fill="{red}"/><path d="M21 21 L43 43 M43 21 L21 43" stroke="{paper}" stroke-width="9"/>""",
	"tick": """<circle cx="32" cy="32" r="26" fill="{mint}"/><path d="M19 33 L28 43 L46 22" stroke="{paper}" stroke-width="9"/>""",
	"arrow": """<path d="M6 24 H32 V10 L58 32 L32 54 V40 H6 Z" fill="{gold}"/>""",
	"back": """<path d="M58 24 H32 V10 L6 32 L32 54 V40 H58 Z" fill="{gold}"/>""",
	"bag": """<path d="M22 18 L17 5 Q25 10 32 5 Q39 10 47 5 L42 18 Z" fill="{tan}"/><path d="M22 18 H42 Q61 36 57 48 Q54 60 32 60 Q10 60 7 48 Q3 36 22 18 Z" fill="{tan}"/><path d="M21 19 H43" stroke-width="6"/><path d="M38 32 Q27 27 26 33 Q26 37 32 38 Q39 40 37 45 Q33 50 25 45 M32 26 V52" stroke-width="3.5"/>""",
	"lock": """<path d="M19 30 V20 Q19 7 32 7 Q45 7 45 20 V30" stroke-width="8"/><path d="M11 29 H53 V58 H11 Z" fill="{mint}"/><circle cx="32" cy="41" r="5" fill="{ink}"/><path d="M32 43 V50" stroke-width="5"/>""",
	"warn": """<path d="M32 5 L61 56 H3 Z" fill="{red}"/><path d="M32 22 V38" stroke="{paper}" stroke-width="8"/><circle cx="32" cy="48" r="4.5" fill="{paper}" stroke="none"/>""",
	"crate": """<path d="M7 19 H57 V58 H7 Z" fill="{tan}"/><path d="M5 11 H59 V21 H5 Z" fill="{gold}"/><path d="M32 25 L36 35 L47 36 L39 43 L41 54 L32 48 L23 54 L25 43 L17 36 L28 35 Z" fill="{gold}" stroke-width="3"/>""",
	"tower": """<path d="M19 26 H45 V59 H19 Z" fill="{paper}"/><path d="M14 27 L32 4 L50 27 Z" fill="{red}"/><circle cx="32" cy="38" r="9" fill="{sky}"/><path d="M32 38 V32 M32 38 H37" stroke-width="3"/><path d="M27 59 V50 H37 V59" fill="{gold}"/>""",
	"bolt": """<path d="M36 3 L10 37 H28 L24 61 L54 24 H35 L45 3 Z" fill="{gold}"/>""",
	"mouse": """<path d="M13 26 Q13 6 32 6 Q51 6 51 26 V40 Q51 59 32 59 Q13 59 13 40 Z" fill="{paper}"/><path d="M13 27 Q13 6 32 6 V27 Z" fill="{red}"/><path d="M13 28 H51 M32 7 V27"/>""",
	"wheel": """<path d="M13 26 Q13 6 32 6 Q51 6 51 26 V40 Q51 59 32 59 Q13 59 13 40 Z" fill="{paper}"/><path d="M27 13 H37 V30 H27 Z" fill="{gold}"/>""",
	"aim": """<circle cx="32" cy="32" r="20" fill="{paper}"/><circle cx="32" cy="32" r="7" fill="{red}"/><path d="M32 3 V18 M32 46 V61 M3 32 H18 M46 32 H61" stroke-width="6"/>""",
	"stars": """<path d="M22 6 L27 18 L40 20 L30 28 L33 41 L22 34 L11 41 L14 28 L4 20 L17 18 Z" fill="{gold}"/><path d="M47 32 L50 40 L59 41 L52 47 L54 56 L47 51 L39 56 L41 47 L35 41 L44 40 Z" fill="{gold}"/>""",
	"eye": """<path d="M4 32 Q18 12 32 12 Q46 12 60 32 Q46 52 32 52 Q18 52 4 32 Z" fill="{paper}"/><circle cx="32" cy="32" r="11" fill="{violet}"/><circle cx="32" cy="32" r="4" fill="{ink}"/>""",
	"eyeoff": """<path d="M4 32 Q18 12 32 12 Q46 12 60 32 Q46 52 32 52 Q18 52 4 32 Z" fill="{paper}"/><circle cx="32" cy="32" r="10" fill="{steel}"/><path d="M10 56 L54 8" stroke-width="11"/><path d="M10 56 L54 8" stroke="{red}" stroke-width="5"/>""",
	"person": """<circle cx="32" cy="20" r="13" fill="{gold}"/><path d="M8 59 Q9 37 32 37 Q55 37 56 59 Z" fill="{sky}"/>""",
	"tackle": """<path d="M32 3 L39 18 L55 9 L49 26 L62 33 L48 40 L55 56 L38 47 L32 61 L26 47 L9 56 L16 40 L2 33 L15 26 L9 9 L25 18 Z" fill="{red}"/><path d="M21 27 H41 Q47 27 47 33 Q47 43 34 44 H21 Z" fill="{paper}"/><path d="M28 27 V35 M35 27 V35" stroke-width="3"/>""",
	"zip": """<path d="M3 8 L61 28" stroke-width="5"/><circle cx="31" cy="18" r="7" fill="{steel}"/><path d="M31 24 V34 M23 34 H39" stroke-width="6"/><circle cx="31" cy="42" r="6" fill="{gold}"/><path d="M31 48 L24 60 M31 48 L39 59" stroke-width="6"/>""",
	"shield": """<path d="M32 4 L55 13 Q56 44 32 60 Q8 44 9 13 Z" fill="{violet}"/><path d="M21 32 L29 40 L44 23" stroke="{paper}" stroke-width="7"/>""",
	"run": """<path d="M26 12 L52 32 L26 52 Z M8 16 L24 32 L8 48" fill="{gold}"/>""",
	"jump": """<path d="M32 5 L52 27 H40 V44 H24 V27 H12 Z" fill="{sky}"/><path d="M8 57 H56" stroke-width="7"/>""",
	"trash": """<path d="M15 20 L19 59 H45 L49 20 Z" fill="{steel}"/><path d="M9 14 H55" stroke-width="7"/><path d="M24 13 V6 H40 V13 M25 28 L27 50 M39 28 L37 50"/>""",
	"pause": """<path d="M14 8 H27 V56 H14 Z M37 8 H50 V56 H37 Z" fill="{gold}"/>""",
	"play": """<path d="M14 7 L56 32 L14 57 Z" fill="{paper}"/>""",
	"power": """<path d="M19 16 Q8 24 8 36 Q10 57 32 58 Q54 57 56 36 Q56 24 45 16" stroke-width="12"/><path d="M19 16 Q8 24 8 36 Q10 57 32 58 Q54 57 56 36 Q56 24 45 16" stroke="{paper}" stroke-width="5"/><path d="M32 5 V32" stroke-width="12"/><path d="M32 6 V31" stroke="{paper}" stroke-width="5"/>""",
	"leave": """<path d="M8 6 H36 V58 H8 Z" fill="{gold}"/><path d="M26 26 H44 V16 L61 32 L44 48 V38 H26 Z" fill="{paper}"/>""",
	"join": """<path d="M30 6 H58 V58 H30 Z" fill="{gold}"/><path d="M4 26 H22 V16 L40 32 L22 48 V38 H4 Z" fill="{paper}"/>""",
	"network": """<path d="M32 26 V42 M14 50 V42 H50 V50" stroke-width="5"/><path d="M19 6 H45 V26 H19 Z" fill="{sky}"/><path d="M4 46 H24 V59 H4 Z M40 46 H60 V59 H40 Z" fill="{paper}"/>""",
	"friends": """<circle cx="22" cy="22" r="11" fill="{pink}"/><path d="M3 55 Q4 36 22 36 Q40 36 41 55 Z" fill="{pink}"/><circle cx="44" cy="26" r="10" fill="{sky}"/><path d="M29 59 Q29 40 45 40 Q61 40 61 59 Z" fill="{sky}"/>""",
	"invite": """<circle cx="24" cy="20" r="12" fill="{gold}"/><path d="M3 57 Q4 36 24 36 Q44 36 45 57 Z" fill="{sky}"/><path d="M49 14 V38 M37 26 H61" stroke-width="11"/><path d="M49 15 V37 M38 26 H60" stroke="{paper}" stroke-width="4"/>""",
	"pin": """<path d="M32 60 Q11 36 11 24 Q13 5 32 4 Q51 5 53 24 Q53 36 32 60 Z" fill="{red}"/><circle cx="32" cy="24" r="8" fill="{paper}"/>""",
	"copy": """<path d="M9 6 H41 V46 H9 Z" fill="{sky}"/><path d="M22 18 H55 V59 H22 Z" fill="{paper}"/><path d="M29 30 H48 M29 39 H48 M29 48 H41" stroke-width="3.5"/>""",
	"rematch": """<path d="M50 24 Q44 10 30 10 Q10 12 10 32 Q12 53 32 54 Q46 54 52 42" stroke-width="13"/><path d="M50 24 Q44 10 30 10 Q10 12 10 32 Q12 53 32 54 Q46 54 52 42" stroke="{paper}" stroke-width="6"/><path d="M60 8 L58 34 L36 26 Z" fill="{paper}"/>""",
	"help": """<circle cx="32" cy="32" r="27" fill="{paper}"/><path d="M22 25 Q23 14 33 15 Q43 16 42 25 Q41 31 32 34 V40" stroke-width="7"/><circle cx="32" cy="49" r="4.5" fill="{ink}"/>""",
	"cone": """<path d="M24 8 H40 L51 52 H13 Z" fill="{red}"/><path d="M20 24 H44 L47 36 H17 Z" fill="{paper}" stroke-width="3"/><path d="M5 52 H59 V60 H5 Z" fill="{red}"/>""",
	"trophy": """<path d="M17 12 H6 Q5 32 21 32 M47 12 H58 Q59 32 43 32" stroke-width="5"/><path d="M16 6 H48 V22 Q46 39 32 40 Q18 39 16 22 Z" fill="{gold}"/><path d="M27 39 H37 V49 H27 Z M17 49 H47 V59 H17 Z" fill="{gold}"/>""",
	"debt": """<circle cx="32" cy="32" r="26" fill="{red}"/><path d="M36 6 L24 26 L38 36 L27 58" stroke="{paper}" stroke-width="6"/>""",
	"unplug": """<path d="M4 60 L18 46" stroke-width="7"/><path d="M12 38 L26 52 L34 44 Q38 34 30 30 Q22 26 20 30 Z" fill="{steel}"/><path d="M38 14 L50 26 L60 16 M52 26 L42 36 Q32 32 28 22 L38 12 Z" fill="{steel}"/><path d="M60 4 L52 12"/>""",
	"gear": """<path d="M27 4 H37 L39 13 L47 9 L55 17 L51 25 L60 27 V37 L51 39 L55 47 L47 55 L39 51 L37 60 H27 L25 51 L17 55 L9 47 L13 39 L4 37 V27 L13 25 L9 17 L17 9 L25 13 Z" fill="{steel}"/><circle cx="32" cy="32" r="10" fill="{gold}"/>""",
	"speaker": """<path d="M6 23 H18 L34 8 V56 L18 41 H6 Z" fill="{gold}"/><path d="M43 22 Q50 32 43 42 M50 13 Q64 32 50 51" stroke-width="6"/>""",
	"gamepad": """<path d="M16 17 H48 Q60 19 61 40 Q61 54 52 52 L42 42 H22 L12 52 Q3 54 3 40 Q4 19 16 17 Z" fill="{violet}"/><path d="M18 24 V36 M12 30 H24" stroke="{paper}" stroke-width="5"/><circle cx="44" cy="26" r="3.5" fill="{paper}" stroke="none"/><circle cx="50" cy="33" r="3.5" fill="{paper}" stroke="none"/>""",
	"invert": """<path d="M19 5 L33 22 H25 V54 H13 V22 H5 Z" fill="{sky}"/><path d="M45 59 L31 42 H39 V10 H51 V42 H59 Z" fill="{gold}"/>""",
	"fullscreen": """<path d="M6 10 H58 V54 H6 Z" fill="{sky}"/><path d="M14 27 V18 H23 M41 18 H50 V27 M50 37 V46 H41 M23 46 H14 V37" stroke="{paper}" stroke-width="5"/>""",
	"vsync": """<path d="M5 8 H59 V46 H5 Z" fill="{paper}"/><path d="M24 47 L20 58 H44 L40 47 Z" fill="{steel}"/><path d="M15 33 Q22 12 32 27 Q42 42 49 21" stroke="{red}" stroke-width="5"/>""",
	"motion": """<circle cx="42" cy="32" r="17" fill="{gold}"/><path d="M4 20 H24 M3 32 H17 M4 44 H24" stroke-width="6"/>""",
	"dial": """<circle cx="32" cy="32" r="28" fill="{steel}"/><circle cx="32" cy="32" r="20" fill="{paper}"/><path d="M32 32 L32 12 A20 20 0 0 1 50 24 Z" fill="{mint}" stroke-width="2.5"/><path d="M32 32 L43 19" stroke="{red}" stroke-width="5"/><circle cx="32" cy="32" r="4" fill="{gold}" stroke-width="3"/>""",
	# Player symbols, in the order of Tokens.PLAYER_SYMBOLS.
	"symbol_0": """<circle cx="32" cy="32" r="23" fill="{accent}" stroke-width="7"/>""",
	"symbol_1": """<path d="M32 7 L58 54 H6 Z" fill="{accent}" stroke-width="7"/>""",
	"symbol_2": """<path d="M11 11 H53 V53 H11 Z" fill="{accent}" stroke-width="7"/>""",
	"symbol_3": """<path d="M32 5 L58 32 L32 59 L6 32 Z" fill="{accent}" stroke-width="7"/>""",
	"symbol_4": """<path d="M32 4 L40 23 L61 25 L45 39 L50 60 L32 49 L14 60 L19 39 L3 25 L24 23 Z"
		fill="{accent}" stroke-width="6"/>""",
	"symbol_5": """<path d="M22 6 H42 V22 H58 V42 H42 V58 H22 V42 H6 V22 H22 Z" fill="{accent}" stroke-width="7"/>""",
	# Street marks: the "icon" field of the city file.
	"street_diamond": """<path d="M32 6 L56 32 L32 58 L8 32 Z" fill="{accent}" stroke-width="6"/>""",
	"street_drop": """<path d="M32 5 Q54 32 52 42 Q50 59 32 59 Q14 59 12 42 Q10 32 32 5 Z" fill="{accent}" stroke-width="6"/>""",
	"street_crown": """<path d="M9 52 L5 15 L21 29 L32 9 L43 29 L59 15 L55 52 Z" fill="{accent}" stroke-width="6"/>""",
	"street_leaf": """<path d="M10 54 Q6 10 56 8 Q56 56 10 54 Z" fill="{accent}" stroke-width="6"/>
		<path d="M10 54 L40 24" fill="none"/>""",
	"street_square": """<path d="M10 10 H54 V54 H10 Z" fill="{accent}" stroke-width="6"/>""",
	"street_note": """<path d="M5 17 H59 V47 H5 Z" fill="{accent}" stroke-width="6"/><circle cx="32" cy="32" r="8" fill="{paper}"/>""",
	"street_flower": """<g fill="{accent}" stroke-width="5"><circle cx="32" cy="15" r="11"/><circle cx="49" cy="28" r="11"/>
		<circle cx="42" cy="48" r="11"/><circle cx="22" cy="48" r="11"/><circle cx="15" cy="28" r="11"/></g>
		<circle cx="32" cy="33" r="9" fill="{paper}"/>""",
	"street_coin": """<circle cx="32" cy="32" r="24" fill="{accent}" stroke-width="6"/><circle cx="32" cy="32" r="10" fill="{paper}"/>""",
}

## 128x128 portraits of the four characters; {mask} is the shared burglar face.
const PORTRAITS: Dictionary = {
	"oinkers": """<path d="M28 40 L22 8 L52 26 Z M100 40 L106 8 L76 26 Z" fill="{pink}"/>
		<path d="M44 106 V118 H56 V110 M84 106 V118 H72 V110" fill="{pd}"/>
		<ellipse cx="64" cy="70" rx="48" ry="44" fill="{pink}"/>
		<path d="M52 28 H76 V34 H52 Z" fill="{ink}"/><circle cx="64" cy="21" r="10" fill="{gold}"/>
		<circle cx="14" cy="80" r="9" fill="{paper}"/><circle cx="114" cy="80" r="9" fill="{paper}"/>
		{mask}
		<ellipse cx="64" cy="83" rx="17" ry="13" fill="{pd}"/>
		<ellipse cx="57" cy="83" rx="3" ry="5" fill="{ink}" stroke="none"/>
		<ellipse cx="71" cy="83" rx="3" ry="5" fill="{ink}" stroke="none"/>""",
	"vaultie": """<path d="M36 104 V118 H52 V104 M76 104 V118 H92 V104" fill="{sd}"/>
		<path d="M46 20 Q46 6 64 6 Q82 6 82 20" fill="none" stroke-width="8"/>
		<path d="M24 24 Q24 18 30 18 H98 Q104 18 104 24 V102 Q104 108 98 108 H30 Q24 108 24 102 Z" fill="{steel}"/>
		<path d="M33 62 H95 V99 H33 Z" fill="{sl}"/>
		<circle cx="13" cy="80" r="9" fill="{paper}"/><circle cx="115" cy="80" r="9" fill="{paper}"/>
		{mask}
		<circle cx="58" cy="81" r="14" fill="{paper}"/><circle cx="58" cy="81" r="4" fill="{gold}"/>
		<path d="M58 81 L66 73 M58 68 V71 M45 81 H48 M58 91 V94" fill="none" stroke-width="3"/>
		<path d="M81 70 H89 V94 H81 Z" fill="{gold}"/>""",
	"sackett": """<path d="M50 108 V118 H60 V110 M78 108 V118 H68 V110" fill="{tl}"/>
		<path d="M46 30 L36 8 Q50 14 56 6 Q64 14 72 6 Q78 14 92 8 L82 30 Z" fill="{tan}"/>
		<path d="M46 28 H82 Q118 62 112 88 Q108 112 64 112 Q20 112 16 88 Q10 62 46 28 Z" fill="{tan}"/>
		<path d="M43 30 H85" stroke="{ink}" stroke-width="10"/><path d="M45 30 H83" stroke="{gold}" stroke-width="4"/>
		<circle cx="14" cy="90" r="9" fill="{paper}"/><circle cx="114" cy="90" r="9" fill="{paper}"/>
		{mask}
		<path d="M75 80 Q64 72 56 80 Q55 88 65 89 Q76 91 72 98 Q64 104 53 97 M64 71 V106" fill="none" stroke-width="5"/>""",
	"ching": """<path d="M40 104 V118 H54 V104 M74 104 V118 H88 V104" fill="{red}"/>
		<path d="M36 14 Q64 2 92 14 V30 H36 Z" fill="{gold}"/>
		<path d="M30 30 Q30 24 36 24 H92 Q98 24 98 30 V72 H30 Z" fill="{red}"/>
		<path d="M20 68 H108 V106 Q108 110 104 110 H24 Q20 110 20 106 Z" fill="{red}"/>
		<g fill="{paper}" stroke-width="3"><circle cx="40" cy="78" r="5"/><circle cx="56" cy="78" r="5"/>
		<circle cx="72" cy="78" r="5"/><circle cx="88" cy="78" r="5"/></g>
		<path d="M36 90 H92 V102 H36 Z" fill="{gold}"/><path d="M56 96 H72" />
		<circle cx="12" cy="86" r="9" fill="{paper}"/><circle cx="116" cy="86" r="9" fill="{paper}"/>
		{mask}""",
}

static var _cache: Dictionary = {}


## A 64x64 picture by name. accent colours the parts that change (roofs, symbols, marks).
static func icon(id: String, accent: Color = Tokens.ALARM_RED) -> Texture2D:
	var key: String = "i:%s:%s" % [id, accent.to_html()]
	if not _cache.has(key):
		var body: String = ICONS.get(id, ICONS["star"])
		_cache[key] = _raster(64, body, accent, ICON_SCALE)
	return _cache[key]


## An award: a ribboned gold medal with the icon of what it was for.
static func medal(inner: String) -> Texture2D:
	var key: String = "m:" + inner
	if not _cache.has(key):
		var body: String = """<path d="M14 2 L30 2 L36 24 L24 28 Z" fill="{red}"/>
			<path d="M50 2 L34 2 L28 24 L40 28 Z" fill="{sky}"/><circle cx="32" cy="40" r="22" fill="{gold}"/>
			<g transform="translate(17.3 25.3) scale(0.46)" stroke-width="6">""" + str(ICONS.get(inner, ICONS["star"])) + "</g>"
		_cache[key] = _raster(64, body, Tokens.ALARM_RED, ICON_SCALE)
	return _cache[key]


## A mark or symbol on a paper disc, so it reads on any colour.
static func badge(id: String, accent: Color) -> Texture2D:
	var key: String = "b:%s:%s" % [id, accent.to_html()]
	if not _cache.has(key):
		var body: String = """<circle cx="32" cy="32" r="29" fill="{paper}"/>
			<g transform="translate(12 12) scale(0.625)" stroke-width="6">""" + str(ICONS.get(id, ICONS["star"])) + "</g>"
		_cache[key] = _raster(64, body, accent, ICON_SCALE)
	return _cache[key]


static func portrait(character: String) -> Texture2D:
	var key: String = "p:" + character
	if not _cache.has(key):
		var body: String = str(PORTRAITS.get(character, PORTRAITS["oinkers"]))
		var y: int = 46 if character == "ching" else (50 if character == "vaultie" else 58)
		_cache[key] = _raster(128, body.replace("{mask}", _mask(y)), Tokens.INK, PORTRAIT_SCALE)
	return _cache[key]


## The player's shape in the player's colour; symbol is one of Tokens.PLAYER_SYMBOLS.
static func player_symbol(symbol: String, color: Color) -> Texture2D:
	return icon("symbol_%d" % maxi(Tokens.PLAYER_SYMBOLS.find(symbol), 0), color)


## A picture that keeps its shape inside a square of the given side.
static func rect(parent: Node, texture: Texture2D, side: float) -> TextureRect:
	var node: TextureRect = TextureRect.new()
	node.texture = texture
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	node.custom_minimum_size = Vector2(side, side)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node


static func _mask(y: int) -> String:
	return ("""<g transform="translate(0 %d)"><path d="M26 -2 Q44 -12 64 -4 Q84 -12 102 -2 Q104 14 86 15 Q72 16 64 7 """ % y) \
			+ """Q56 16 42 15 Q24 14 26 -2 Z" fill="{ink}"/>
		<ellipse cx="47" cy="3" rx="8" ry="7" fill="{paper}" stroke="none"/>
		<ellipse cx="81" cy="3" rx="8" ry="7" fill="{paper}" stroke="none"/>
		<circle cx="49" cy="4" r="3.5" fill="{ink}" stroke="none"/>
		<circle cx="79" cy="4" r="3.5" fill="{ink}" stroke="none"/></g>"""


static func _palette(accent: Color) -> Dictionary:
	var tan: Color = Tokens.LOOT_GOLD.lerp(Tokens.GREY_FLOOR, 0.55)
	var values: Dictionary = {"ink": Tokens.INK, "paper": Tokens.PAPER, "gold": Tokens.LOOT_GOLD,
			"gd": Tokens.LOOT_GOLD.darkened(0.3), "red": Tokens.ALARM_RED, "mint": Tokens.CASH_MINT,
			"leaf": Tokens.CASH_MINT.lerp(Tokens.PAPER, 0.4), "violet": Tokens.GADGET_VIOLET,
			"pink": Tokens.PINK, "pd": Tokens.PINK.darkened(0.18), "steel": Tokens.STEEL,
			"sd": Tokens.STEEL.darkened(0.25), "sl": Tokens.STEEL.lightened(0.3), "sky": Tokens.SKY,
			"tan": tan, "tl": tan.darkened(0.25), "accent": accent}
	var hex: Dictionary = {}
	for name: String in values:
		hex[name] = "#" + (values[name] as Color).to_html(false)
	return hex


static func _raster(units: int, body: String, accent: Color, scale: float) -> Texture2D:
	var svg: String = ("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"%d\" height=\"%d\" viewBox=\"0 0 %d %d\">" \
			% [units, units, units, units]) \
			+ "<g stroke=\"{ink}\" stroke-width=\"4\" stroke-linejoin=\"round\" stroke-linecap=\"round\" fill=\"none\">" \
			+ body + "</g></svg>"
	var image: Image = Image.new()
	var error: Error = image.load_svg_from_string(svg.format(_palette(accent)), scale)
	if error != OK:
		push_error("Bad SVG art")
		return PlaceholderTexture2D.new()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
