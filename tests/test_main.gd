extends TestCase

# The whole app on the recorded table from fixtures/table.jsonl.
# PocketAR only raycasts against frames that were drawn, so this needs a window (not --headless).

var main: Control


func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func test_place_board_and_build() -> void:
	if DisplayServer.get_name() == "headless":
		return
	await frames(10)
	var center: Vector2 = main.ar.size / 2
	main._place_board(center)
	check(main.board != null, "no board")
	check(main.get_node("%Tools").visible)
	check_eq(main.ar.plane_finding_mode, PocketAR.PLANE_FINDING_DISABLED)

	await get_tree().physics_frame
	main.builder.aim(main.ar.screen_to_ray(center))
	main.builder.act()
	main.builder.aim(main.ar.screen_to_ray(center))
	main.builder.act()
	check_eq(main.board.bricks.size(), 2)
	check_eq(main.board.bricks[1].level, 3)

	main.get_node("%Smaller").pressed.emit()
	check_eq(main.board.size, 8)
	check_eq(main.get_node("%BoardSize").text, "Board 8x8")
	check(main.get_node("%Smaller").disabled)
	main.get_node("%Bigger").pressed.emit()
	check_eq(main.board.size, 16)
	check(not main.get_node("%Smaller").disabled)

	main._remove_board()
	check(main.board == null)
	check(not main.get_node("%Tools").visible)
	check_eq(main.ar.plane_finding_mode, PocketAR.PLANE_FINDING_HORIZONTAL)


func test_tap_next_to_table_does_nothing() -> void:
	await frames(10)
	main._place_board(Vector2(240, 5))
	check(main.board == null)
