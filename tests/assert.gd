# Base class for tests: assertion helpers that collect failures.
# Test-only, never exported.
class_name TestCase
extends RefCounted

var failures: PackedStringArray = []
## Set by the runner so tests can add nodes to the tree and wait for physics frames.
var tree: SceneTree


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func equal(actual: Variant, expected: Variant, message: String) -> void:
	check(actual == expected, "%s (got %s, expected %s)" % [message, actual, expected])


func near(actual: float, expected: float, tolerance: float, message: String) -> void:
	check(absf(actual - expected) <= tolerance,
			"%s (got %.3f, expected %.3f +/- %.3f)" % [message, actual, expected, tolerance])


## Called after every test method; override to free nodes.
func after_each() -> void:
	pass
