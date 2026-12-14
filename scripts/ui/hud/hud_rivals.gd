# Top left: a slip with everybody on it, richest first: place, symbol, name, money, and the shop on
# their head if they carry one. Local only.
extends Control

const Art := preload("res://scripts/art/card_icons.gd")
const Style := preload("res://scripts/art/ui_theme.gd")
const WIDE: float = 436.0
const ROW: float = 44.0

var view: MatchView
var session: ClientSession

var _paper: Control = Control.new()
## Peer id -> line on the slip, sliding towards the real one.
var _lines: Dictionary = {}


func _ready() -> void:
	_paper.position = Vector2(52, 40)
	_paper.rotation_degrees = -1.5
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_paper.draw.connect(_draw_slip)
	add_child(_paper)


func _process(delta: float) -> void:
	visible = session.state.has("players") and session.phase() != MatchSim.Phase.WARMUP
	if not visible:
		return
	var order: Array = session.ranking()
	for peer: int in _lines.keys():
		if not order.has(peer):
			_lines.erase(peer)
	for place: int in order.size():
		_lines[order[place]] = lerpf(_lines.get(order[place], float(place)), float(place), 1.0 - exp(-9.0 * delta))
	_paper.queue_redraw()


func _draw_slip() -> void:
	_paper.draw_style_box(Style.sheet(0.0), Rect2(0, 0, WIDE, _lines.size() * ROW + 26.0))
	var order: Array = session.ranking()
	for peer: int in _lines:
		var info: Dictionary = session.state["players"].get(peer, {})
		if info.is_empty():
			continue
		var mine: bool = peer == session.my_id()
		var base: float = 13.0 + float(_lines[peer]) * ROW + 32.0
		var ink: Color = Color(Tokens.ALARM_RED if mine else Tokens.INK, 1.0 if info["connected"] else 0.4)
		var font: Font = Style.type_font()
		_paper.draw_string(font, Vector2(18, base), str(order.find(peer) + 1), HORIZONTAL_ALIGNMENT_LEFT, 30, 28, ink)
		_paper.draw_texture_rect(Art.player_symbol(Tokens.PLAYER_SYMBOLS[info["slot"]], Tokens.on_paper(view.color_of(peer))),
				Rect2(48, base - 22, 24, 24), false)
		_paper.draw_string(font, Vector2(84, base), _short(str(info["name"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 28, ink)
		if info["carrying"] != 0:
			var house: Dictionary = session.state["houses"].get(info["carrying"], {})
			if not house.is_empty():
				_paper.draw_texture_rect(Art.icon(house["kind"]), Rect2(WIDE - 132, base - 25, 30, 30), false)
		_paper.draw_string(font, Vector2(WIDE - 92, base), "$%d" % info["coins"], HORIZONTAL_ALIGNMENT_RIGHT, 74, 28, ink)


## Twelve letters fit beside the money.
static func _short(text: String) -> String:
	return text if text.length() <= 12 else text.left(11) + "…"
