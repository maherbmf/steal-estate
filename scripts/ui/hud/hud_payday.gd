# The words and numbers of the payday show: whose street is on screen, their coins counting up,
# and at the end the ranking sliding into its new order. Local only.
extends Control

const Art := preload("res://scripts/art/card_icons.gd")
const Style := preload("res://scripts/art/ui_theme.gd")
const PaydayShow := preload("res://scripts/match/payday_show.gd")
const ROW: float = 84.0
const WIDE: float = 900.0

var view: MatchView
var session: ClientSession

## Peer id -> place on screen, which slides towards the real one.
var _places: Dictionary = {}
var _shown: Dictionary = {}
var _ranked: bool = false
var _moved: bool = false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(delta: float) -> void:
	var show: PaydayShow = view.show
	if not show.running():
		if visible:
			visible = false
			_places.clear()
			_shown.clear()
			_ranked = false
			_moved = false
		return
	visible = true
	for row: Dictionary in show.data["rows"]:
		var peer: int = row["id"]
		var now: float = _shown.get(peer, float(row["before"]))
		var goal: float = float(show.coins_of(peer))
		_shown[peer] = move_toward(now, goal, maxf(absf(goal - now) * 10.0, 14.0) * delta)
	if show.at_ranking():
		_slide(delta)
	queue_redraw()


## First the old order, then everyone moves to where the new coins put them.
func _slide(delta: float) -> void:
	var rows: Array = view.show.data["rows"]
	if not _ranked:
		_ranked = true
		var old: Array = rows.duplicate()
		old.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["before"] > b["before"])
		for index: int in old.size():
			_places[old[index]["id"]] = float(index)
	var since: float = view.show.elapsed() - PaydayShow.INTRO_S - rows.size() * Rules.f(&"match.payday_per_street_s")
	if since < 0.7:
		return
	var now: Array = rows.duplicate()
	now.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["before"]) + int(a["total"]) > int(b["before"]) + int(b["total"]))
	for index: int in now.size():
		var peer: int = now[index]["id"]
		if not _moved and peer == session.my_id() and index < roundi(_places[peer]):
			Feedback.play(&"rank_up")
		_places[peer] = lerpf(_places[peer], float(index), 1.0 - exp(-6.0 * delta))
	_moved = true


func _draw() -> void:
	var show: PaydayShow = view.show
	if not show.running():
		return
	if show.at_ranking():
		_draw_ranking()
		return
	var peer: int = show.current()
	if peer == 0:
		_draw_title(show)
		return
	# A receipt for the street on screen.
	var area: Rect2 = Rect2(size.x * 0.5 - 390, size.y - 176, 780, 190)
	draw_style_box(Style.sheet(0.0), area)
	var info: Dictionary = session.state["players"].get(peer, {})
	draw_texture_rect(Art.portrait(info.get("character", "oinkers")), Rect2(area.position + Vector2(28, 22), Vector2(118, 118)), false)
	draw_texture_rect(_symbol(peer), Rect2(area.position + Vector2(172, 66), Vector2(34, 34)), false)
	draw_string(Style.heavy_font(), area.position + Vector2(222, 100), str(info.get("name", "?")).left(14), HORIZONTAL_ALIGNMENT_LEFT, 340, 48, Tokens.INK)
	draw_string(Style.type_font(), area.position + Vector2(area.size.x - 260, 106), "$%d" % roundi(_shown.get(peer, 0.0)),
			HORIZONTAL_ALIGNMENT_RIGHT, 224, 70, Tokens.INK)


func _symbol(peer: int) -> Texture2D:
	var info: Dictionary = session.state["players"].get(peer, {})
	return Art.player_symbol(Tokens.PLAYER_SYMBOLS[int(info.get("slot", 0))], Tokens.on_paper(view.color_of(peer)))


func _draw_title(show: PaydayShow) -> void:
	var font: Font = Style.heavy_font()
	var rent: bool = int(show.data["rent"]) > 1
	var area: Rect2 = Rect2(size.x * 0.5 - 420, 210, 840, 250 if rent else 190)
	draw_style_box(Style.sheet(0.0), area)
	for y: float in [22.0, 158.0]:
		draw_rect(Rect2(area.position + Vector2(40, y), Vector2(area.size.x - 80, 4)), Tokens.INK)
	draw_string(font, area.position + Vector2(0, 132), tr("PAYDAY"), HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 118, Tokens.INK)
	if rent:
		draw_string(font, area.position + Vector2(0, 216), tr("NEWS_RENT") % show.data["rent"], HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 44, Tokens.ALARM_RED)


## The ledger: one sheet, ruled lines, sums on the right.
func _draw_ranking() -> void:
	var font: Font = Style.heavy_font()
	var typed: Font = Style.type_font()
	var rows: Array = view.show.data["rows"]
	var tall: float = rows.size() * ROW + 176.0
	var sheet: Rect2 = Rect2((size.x - WIDE) * 0.5, (size.y - tall) * 0.5, WIDE, tall)
	draw_style_box(Style.sheet(0.0), sheet)
	var left: float = sheet.position.x + 52.0
	var wide: float = WIDE - 104.0
	draw_string(font, Vector2(left, sheet.position.y + 88), tr("PAYDAY_AFTER") % view.show.data["day"], HORIZONTAL_ALIGNMENT_LEFT, wide, 58, Tokens.INK)
	var top: float = sheet.position.y + 118.0
	draw_rect(Rect2(left, top, wide, 4), Tokens.INK)
	for index: int in rows.size():
		draw_rect(Rect2(left, top + (index + 1) * ROW, wide, 2), Color(Tokens.INK, 0.28))
	for row: Dictionary in rows:
		var peer: int = row["id"]
		var info: Dictionary = session.state["players"].get(peer, {})
		var place: float = _places.get(peer, 0.0)
		var at: Vector2 = Vector2(left, top + place * ROW)
		var ink: Color = Tokens.ALARM_RED if peer == session.my_id() else Tokens.INK
		draw_string(typed, at + Vector2(0, 56), str(roundi(place) + 1), HORIZONTAL_ALIGNMENT_LEFT, 40, 40, ink)
		draw_texture_rect(Art.portrait(info.get("character", "oinkers")), Rect2(at + Vector2(48, 8), Vector2(68, 68)), false)
		draw_texture_rect(_symbol(peer), Rect2(at + Vector2(132, 30), Vector2(26, 26)), false)
		draw_string(font, at + Vector2(172, 56), str(info.get("name", "?")).left(14), HORIZONTAL_ALIGNMENT_LEFT, 300, 38, ink)
		draw_string(typed, at + Vector2(wide - 320, 56), "+%d" % row["total"], HORIZONTAL_ALIGNMENT_RIGHT, 130, 32, Tokens.LEDGER_GREEN)
		draw_string(typed, at + Vector2(wide - 170, 58), "$%d" % (int(row["before"]) + int(row["total"])), HORIZONTAL_ALIGNMENT_RIGHT, 170, 42, ink)
