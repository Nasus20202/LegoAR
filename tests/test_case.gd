class_name TestCase
extends Node


func check(ok: bool, message := "") -> void:
	if not ok:
		var caller: Dictionary = get_stack()[1]
		printerr("  %s:%d %s" % [caller.source, caller.line, message])
		(Engine.get_main_loop() as SceneTree).failures += 1


func check_eq(actual: Variant, expected: Variant) -> void:
	if actual != expected:
		var caller: Dictionary = get_stack()[1]
		printerr("  %s:%d expected %s, got %s" % [caller.source, caller.line, expected, actual])
		(Engine.get_main_loop() as SceneTree).failures += 1
