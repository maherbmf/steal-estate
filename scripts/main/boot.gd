# First scene: normally opens the main menu. Test runs and the test floor can be asked for
# on the command line. Local only.
extends Node

const NET_TEST: String = "res://tests/net/net_test.gd"


func _ready() -> void:
	Game.add_child.call_deferred(load("res://scripts/ui/debug_overlay.gd").new())
	_route.call_deferred()


func _route() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for arg: String in args:
		if arg.begins_with("--net-test=") and ResourceLoader.exists(NET_TEST):
			get_tree().root.add_child(load(NET_TEST).new())
			return
	if args.has("--test-level"):
		Game.open_test_level()
		return
	SteamService.start()
	Game.to_menu()
