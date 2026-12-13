# F3 cycles the lag simulator presets, F4 shows connection numbers. Debug builds only.
extends CanvasLayer

const PRESETS: Array[String] = ["off", "good", "average", "bad", "terrible"]
const PING_LOG_S: float = 5.0

var _label: Label
var _show_net: bool = false
var _last_bytes: int = 0
var _rate: float = 0.0
var _since: float = 0.0
var _since_log: float = 0.0


func _ready() -> void:
	layer = 9
	_label = UiKit.label(self, "", UiKit.SMALL, Tokens.LOOT_GOLD)
	_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_label.offset_left = 16
	_label.offset_top = -130
	set_process_unhandled_input(OS.is_debug_build())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_lag"):
		Net.set_lag(PRESETS[(PRESETS.find(Net.lag_preset) + 1) % PRESETS.size()])
	elif event.is_action_pressed(&"debug_net"):
		_show_net = not _show_net


func _process(delta: float) -> void:
	_since += delta
	if _since >= 1.0:
		_rate = (Net.bytes_sent - _last_bytes) / _since / 1024.0
		_last_bytes = Net.bytes_sent
		_since = 0.0
	_since_log += delta
	if _since_log >= PING_LOG_S and Net.online:
		_since_log = 0.0
		Log.info("NET ping=%d ms sent=%.1f KB/s peers=%d" % [roundi(Net.rtt * 1000), _rate, Net.peers.size()])
	var lines: PackedStringArray = []
	if Net.lag_preset != "off":
		lines.append("Lag simulator: %s (F3)" % Net.lag_preset)
	if _show_net:
		lines.append("Ping %d ms  |  sent %.1f KB/s  |  %s" % [roundi(Net.rtt * 1000), _rate,
				"host" if Net.is_host() else "client"])
	_label.text = "\n".join(lines)
