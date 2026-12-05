extends TestCase

var board := Baseplate.new()


func _ready() -> void:
	add_child(board)


func test_cell_at_corners() -> void:
	var half := Baseplate.SIZE * Lego.STUD / 2
	check_eq(board.cell_at(Vector3(-half + 0.001, 0, -half + 0.001)), Vector2i(0, 0))
	check_eq(board.cell_at(Vector3(half - 0.001, 0, half - 0.001)), Vector2i(15, 15))
	check_eq(board.cell_at(Vector3(0.001, 0, 0.001)), Vector2i(8, 8))


func test_brick_position_is_centred_on_footprint() -> void:
	var pos := board.brick_position(Vector2i(0, 0), Vector2i(2, 4), 0)
	check(pos.is_equal_approx(Vector3(-7 * Lego.STUD, Lego.PLATE, -6 * Lego.STUD)), str(pos))


func test_bricks_stack() -> void:
	var type := BrickType.all[4]
	board.add_brick(Brick.new(type, Color.RED, false), Vector2i(2, 2), 0)
	check_eq(board.level_at(Vector2i(2, 2), type.size), 3)
	check_eq(board.level_at(Vector2i(3, 5), Vector2i(1, 1)), 3)
	check_eq(board.level_at(Vector2i(4, 2), Vector2i(1, 1)), 0)


func test_rotated_footprint() -> void:
	var brick := Brick.new(BrickType.all[4], Color.RED, true)
	check_eq(brick.footprint(), Vector2i(4, 2))
	board.add_brick(brick, Vector2i(0, 0), 0)
	check_eq(board.level_at(Vector2i(3, 1), Vector2i(1, 1)), 3)
	check_eq(board.level_at(Vector2i(0, 2), Vector2i(1, 1)), 0)
