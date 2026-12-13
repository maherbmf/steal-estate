# The local profile (spec 8.4): public stat card, achievements and equipped cosmetics, kept in
# user://profile.json. Local to this computer; only look() is ever sent to other players.
extends RefCounted

const TrialTimes := preload("res://scripts/trials/trial_times.gd")
const ACHIEVEMENTS_PATH: String = "res://data/achievements.json"
const COSMETICS_PATH: String = "res://data/cosmetics.json"
const COURSES_PATH: String = "res://data/trials/courses.json"
const DEFAULT_PATH: String = "user://profile.json"
const SLOTS: Array[String] = ["skin", "hat", "flag", "vault", "effect"]

## Tests point this somewhere else so the player's own profile is never touched.
static var path: String = DEFAULT_PATH

static var _data: Dictionary = {}
static var _achievements: Array = []
static var _cosmetics: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = {"stats": {}, "cards": {}, "unlocked": [], "equipped": {}, "owned": []}
		var saved: Variant = _read(path)
		if saved is Dictionary:
			for key: String in _data:
				if typeof((saved as Dictionary).get(key)) == typeof(_data[key]):
					_data[key] = saved[key]
	return _data


## Forget what is in memory (after changing `path`).
static func reload() -> void:
	_data = {}


static func save() -> void:
	# Headless test runs must not write into the real profile.
	if path == DEFAULT_PATH and DisplayServer.get_name() == "headless":
		return
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data(), "  "))


static func achievements() -> Array:
	if _achievements.is_empty():
		var read: Variant = _read(ACHIEVEMENTS_PATH)
		if read is Array:
			_achievements = read
	return _achievements


## Cosmetic id -> {slot, color, unlock}. `unlock` is an achievement id or "pack".
static func cosmetics() -> Dictionary:
	if _cosmetics.is_empty():
		var read: Variant = _read(COSMETICS_PATH)
		if read is Dictionary:
			_cosmetics = read
	return _cosmetics


static func stat(key: String) -> float:
	if key == "trials" or key == "trial_stars":
		return _trial_stat(key)
	return float(data()["stats"].get(key, 0.0))


static func win_rate() -> int:
	return roundi(100.0 * stat("wins") / stat("matches")) if stat("matches") > 0.0 else 0


static func favourite_card() -> String:
	var best: String = ""
	for id: String in data()["cards"]:
		if best.is_empty() or data()["cards"][id] > data()["cards"][best]:
			best = id
	return best


## What others may see (spec 4.14).
static func public_card() -> Dictionary:
	return {"wins": int(stat("wins")), "win_rate": win_rate(), "heists": int(stat("heists")),
			"tackles": int(stat("tackles")), "banked": stat("banked"),
			"best_streak": int(stat("best_streak")), "favourite": favourite_card()}


static func record_card(id: String) -> void:
	var cards: Dictionary = data()["cards"]
	cards[id] = int(cards.get(id, 0)) + 1


## Adds a finished match. Returns the achievements it unlocked. Solo matches do not count.
static func record_match(results: Dictionary, me: int) -> Array[String]:
	var rows: Array = results.get("rows", [])
	if rows.size() < 2:
		return []
	for row: Dictionary in rows:
		if int(row.get("id", 0)) != me:
			continue
		var won: bool = int(results.get("winner", 0)) == me
		var numbers: Dictionary = row.get("stats", {})
		_add("matches", 1.0)
		for key: String in ["heists", "tackles", "banked", "claims", "tolls", "cards", "knocked"]:
			_add(key, float(numbers.get(key, 0.0)))
		if won:
			_add("wins", 1.0)
			if rows.size() >= 4:
				_add("big_wins", 1.0)
		data()["stats"]["streak"] = stat("streak") + 1.0 if won else 0.0
		_best("best_streak", stat("streak"))
		_best("best_net", float(row.get("net", 0.0)))
		_best("best_heists", float(numbers.get("heists", 0.0)))
		var fresh: Array[String] = check_achievements()
		save()
		_mirror_stats()
		return fresh
	return []


static func is_unlocked(achievement: String) -> bool:
	return achievement in data()["unlocked"]


## Unlocks everything that has been reached; returns only the new ones.
static func check_achievements() -> Array[String]:
	var fresh: Array[String] = []
	for entry: Dictionary in achievements():
		var id: String = entry["id"]
		if not is_unlocked(id) and stat(entry["stat"]) >= float(entry["at"]):
			data()["unlocked"].append(id)
			fresh.append(id)
		# STEAM: repeated for old unlocks too, so offline ones arrive once Steam is running.
		if is_unlocked(id) and SteamService.is_available() and SteamService.has_method(&"unlock_achievement"):
			SteamService.call(&"unlock_achievement", id)
	return fresh


static func can_wear(id: String) -> bool:
	if not cosmetics().has(id):
		return false
	var unlock: String = cosmetics()[id]["unlock"]
	# "pack" items are sold later through Steam, which will fill `owned`.
	return id in data()["owned"] if unlock == "pack" else is_unlocked(unlock)


static func equipped(slot: String) -> String:
	var id: String = str(data()["equipped"].get(slot, ""))
	return id if can_wear(id) else ""


## Empty id takes the slot's item off.
static func equip(slot: String, id: String) -> void:
	if id.is_empty():
		data()["equipped"].erase(slot)
	elif can_wear(id) and cosmetics()[id]["slot"] == slot:
		data()["equipped"][slot] = id
	save()


## The cosmetics this player shows to others: slot -> id, nothing else.
static func look() -> Dictionary:
	var worn: Dictionary = {}
	for slot: String in SLOTS:
		var id: String = equipped(slot)
		if not id.is_empty():
			worn[slot] = id
	return worn


## Counts the cards this player plays, without the match screens having to know about profiles.
static func watch() -> void:
	if not Game.state_changed.is_connected(_on_state):
		Game.state_changed.connect(_on_state)


static func _on_state(state: int) -> void:
	if state == Game.State.MATCH and Game.session != null \
			and not Game.session.game_event.is_connected(_on_event):
		Game.session.game_event.connect(_on_event)


static func _on_event(type: String, event: Dictionary) -> void:
	if type == "card_play" and Game.session != null and event.get("player", 0) == Game.session.my_id():
		record_card(str(event.get("card", "")))


static func _add(key: String, amount: float) -> void:
	data()["stats"][key] = stat(key) + amount


static func _best(key: String, value: float) -> void:
	data()["stats"][key] = maxf(stat(key), value)


static func _trial_stat(key: String) -> float:
	var total: float = 0.0
	var read: Variant = _read(COURSES_PATH)
	if read is Dictionary:
		for course: Dictionary in (read as Dictionary).get("courses", []):
			var best: float = TrialTimes.best(str(course["id"]))
			if best > 0.0:
				total += 1.0 if key == "trials" else float(TrialTimes.stars(course, best))
	return total


## Only when Steam is already running; this never starts it.
static func _mirror_stats() -> void:
	# STEAM: needs SteamService.set_stats() and the game's own app ID.
	if SteamService.is_available() and SteamService.has_method(&"set_stats"):
		var card: Dictionary = public_card()
		card.erase("favourite")
		SteamService.call(&"set_stats", card)


static func _read(file_path: String) -> Variant:
	if not FileAccess.file_exists(file_path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(file_path))
