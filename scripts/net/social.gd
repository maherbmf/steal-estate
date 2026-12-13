# Local mute and report. Nothing here is sent anywhere: mutes are a list on this computer, and a
# report is a line in a local file plus Steam's own profile page, where Steam's report lives.
extends RefCounted

const REPORT_PATH: String = "user://reports.log"
const HIDDEN_NAME: String = "***"


## Steam ids do not change; without Steam the name is all there is.
static func key(player_name: String, steam_id: int) -> String:
	return "s:%d" % steam_id if steam_id > 0 else "n:" + player_name


static func is_muted(player_name: String, steam_id: int) -> bool:
	return (Settings.get_value("social", "muted", []) as Array).has(key(player_name, steam_id))


static func set_muted(player_name: String, steam_id: int, on: bool) -> void:
	var list: Array = (Settings.get_value("social", "muted", []) as Array).duplicate()
	list.erase(key(player_name, steam_id))
	if on:
		list.append(key(player_name, steam_id))
	Settings.set_value("social", "muted", list)


## True when the report was written down.
static func report(player_name: String, steam_id: int, path: String = REPORT_PATH) -> bool:
	var file: FileAccess = FileAccess.open(path,
			FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if file == null:
		Log.warn("Report: could not write " + path)
		return false
	file.seek_end()
	file.store_line(JSON.stringify({"at": Time.get_datetime_string_from_system(true),
			"name": player_name, "steam_id": str(steam_id)}))
	file.close()
	SteamService.show_profile(steam_id)
	return true
