extends TestCase

var board := Baseplate.new()
var builder := Builder.new()


func _ready() -> void:
	add_child(builder)
	add_child(board)
	builder.set_board(board)


# Tap straight down onto a stud cell.
func tap(cell: Vector2i) -> void:
	await get_tree().physics_frame
	var pos := board.to_global(board.brick_position(cell, Vector2i.ONE, 0))
	builder.aim({origin = pos + Vector3.UP, direction = Vector3.DOWN})
	builder.act()


func test_place_and_stack() -> void:
	builder.type = BrickType.named("2x2")
	await tap(Vector2i(4, 4))
	await tap(Vector2i(4, 4))
	check_eq(board.bricks.size(), 2)
	check_eq(board.bricks[0].cell, Vector2i(4, 4))
	check_eq(board.bricks[1].level, 3)


func test_brick_stays_on_board() -> void:
	builder.type = BrickType.named("2x4")
	await tap(Vector2i(15, 15))
	check_eq(board.bricks[0].cell, Vector2i(14, 12))


func test_undo() -> void:
	builder.type = BrickType.named("1x1")
	await tap(Vector2i(1, 1))
	await tap(Vector2i(8, 8))
	builder.undo()
	check_eq(board.bricks.size(), 1)
	check_eq(board.bricks[0].cell, Vector2i(1, 1))


func test_remove_and_paint() -> void:
	builder.type = BrickType.named("1x1")
	await tap(Vector2i(3, 3))
	await tap(Vector2i(6, 6))
	builder.mode = Builder.Mode.PAINT
	builder.color = Lego.COLORS[1]
	await tap(Vector2i(3, 3))
	check_eq(board.bricks[0].color, Lego.COLORS[1])
	builder.mode = Builder.Mode.REMOVE
	await tap(Vector2i(6, 6))
	check_eq(board.bricks.size(), 1)


func test_knock_down() -> void:
	await tap(Vector2i(5, 5))
	await tap(Vector2i(5, 5))
	var brick: Brick = board.bricks[1]
	builder.knock_down()
	check(board.bricks.is_empty())
	for i in 30:
		await get_tree().physics_frame
	check(not brick.freeze)
	check(brick.position.y != board.brick_position(Vector2i(5, 5), Vector2i(2, 4), 3).y, "brick did not move")


func test_no_ghost_on_tile() -> void:
	builder.type = BrickType.named("2x2 tile")
	await tap(Vector2i(4, 4))
	builder.type = BrickType.named("1x1")
	await tap(Vector2i(4, 4))
	check_eq(board.bricks.size(), 1)


func test_build_on_grown_board() -> void:
	builder.type = BrickType.named("1x1")
	await tap(Vector2i(0, 0))
	builder.grow_board()
	check_eq(board.size, 24)
	await tap(Vector2i(23, 23))
	await tap(Vector2i(4, 4))
	check_eq(board.bricks.size(), 3)
	check_eq(board.bricks[1].cell, Vector2i(23, 23))
	check_eq(board.bricks[2].level, 3)


func test_rotate_cycles_four_ways() -> void:
	builder.type = BrickType.named("2x4")
	builder.rotate()
	await tap(Vector2i(15, 15))
	check_eq(board.bricks[0].footprint(), Vector2i(4, 2))
	check_eq(board.bricks[0].cell, Vector2i(12, 14))
	for i in 3:
		builder.rotate()
	check_eq(builder.turns, 0)


func test_shrink_refused_with_bricks_on_edge() -> void:
	builder.type = BrickType.named("1x1")
	await tap(Vector2i(0, 0))
	check(not builder.shrink_board())
	check_eq(board.size, 16)
	builder.undo()
	check(builder.shrink_board())
	check_eq(board.size, 8)


func test_shoot_brings_down_what_it_held_up() -> void:
	builder.type = BrickType.named("1x1")
	for i in 3:
		await tap(Vector2i(4, 4))
	builder.type = BrickType.named("2x4")
	await tap(Vector2i(10, 10))
	check_eq(board.bricks.size(), 4)
	await get_tree().physics_frame
	builder.mode = Builder.Mode.SHOOT
	# from the side, at the bottom brick of the tower
	var bottom := board.brick_position(Vector2i(4, 4), Vector2i.ONE, 0)
	var target := board.to_global(bottom + Vector3(0, 0.012, 0))
	var from := target + Vector3(0.3, 0, 0)
	builder.aim({origin = from, direction = (target - from).normalized()})
	builder.act()
	for i in 30:
		await get_tree().physics_frame
	check_eq(board.bricks.size(), 1)
	check_eq(board.bricks[0].type.name, "2x4")


func test_undo_state() -> void:
	check(not builder.can_undo())
	await tap(Vector2i(3, 3))
	check(builder.can_undo())
	builder.undo()
	check(not builder.can_undo())


func test_shot_hits_exactly_where_aimed() -> void:
	builder.type = BrickType.named("1x1")
	for i in 3:
		await tap(Vector2i(6, 6))
	await get_tree().physics_frame
	builder.mode = Builder.Mode.SHOOT
	# 1.5 m away, slightly from above, at the top brick only
	var top := board.brick_position(Vector2i(6, 6), Vector2i.ONE, 6)
	var target := board.to_global(top + Vector3(0, 0.014, 0))
	var from := target + Vector3(1.2, 0.3, 0.85)
	builder.aim({origin = from, direction = (target - from).normalized()})
	builder.act()
	for i in 20:
		await get_tree().physics_frame
	check_eq(board.bricks.size(), 2)
	check_eq(board.level_at(Vector2i(6, 6), Vector2i.ONE), 6)
