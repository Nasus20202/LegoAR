extends SceneTree

# Runs every test_* method in tests/test_*.gd.
# godot --headless --path . --script res://tests/run.gd

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var count := 0
	for file in DirAccess.get_files_at("res://tests"):
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		for method in load("res://tests/" + file).new().get_method_list():
			if not method.name.begins_with("test_"):
				continue
			var test: Node = load("res://tests/" + file).new()
			root.add_child(test)
			var before := failures
			await test.call(method.name)
			print("%s %s:%s" % ["ok  " if failures == before else "FAIL", file, method.name])
			test.free()
			count += 1
	print("%d tests, %d failed" % [count, failures])
	quit(1 if failures else 0)
