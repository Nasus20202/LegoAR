extends TestCase

var board := Baseplate.new()


func _ready() -> void:
	add_child(board)


func test_cell_at_corners() -> void:
	var half := board.size * Lego.STUD / 2
	check_eq(board.cell_at(Vector3(-half + 0.001, 0, -half + 0.001)), Vector2i(0, 0))
	check_eq(board.cell_at(Vector3(half - 0.001, 0, half - 0.001)), Vector2i(15, 15))
	check_eq(board.cell_at(Vector3(0.001, 0, 0.001)), Vector2i(8, 8))


func test_brick_position_is_centred_on_footprint() -> void:
	var pos := board.brick_position(Vector2i(0, 0), Vector2i(2, 4), 0)
	check(pos.is_equal_approx(Vector3(-7 * Lego.STUD, Lego.PLATE, -6 * Lego.STUD)), str(pos))


func test_bricks_stack() -> void:
	var type := BrickType.named("2x4")
	board.add_brick(Brick.new(type, Color.RED), Vector2i(2, 2), 0)
	check_eq(board.level_at(Vector2i(2, 2), type.size), 3)
	check_eq(board.level_at(Vector2i(3, 5), Vector2i(1, 1)), 3)
	check_eq(board.level_at(Vector2i(4, 2), Vector2i(1, 1)), 0)


func test_rotated_footprint() -> void:
	var brick := Brick.new(BrickType.named("2x4"), Color.RED, 1)
	check_eq(brick.footprint(), Vector2i(4, 2))
	board.add_brick(brick, Vector2i(0, 0), 0)
	check_eq(board.level_at(Vector2i(3, 1), Vector2i(1, 1)), 3)
	check_eq(board.level_at(Vector2i(0, 2), Vector2i(1, 1)), 0)


func test_grow_keeps_bricks_in_place() -> void:
	var brick := Brick.new(BrickType.named("2x2"), Color.RED)
	board.add_brick(brick, Vector2i(0, 0), 0)
	var pos := brick.position
	check(board.grow())
	check_eq(board.size, 24)
	check_eq(brick.cell, Vector2i(4, 4))
	check(board.brick_position(brick.cell, brick.footprint(), 0).is_equal_approx(pos))
	check_eq(board.level_at(Vector2i(5, 5), Vector2i.ONE), 3)
	check_eq(board.cell_at(Vector3(-12 * Lego.STUD + 0.001, 0, 0)), Vector2i(0, 12))
	check(board.shrink())
	check_eq(board.size, 16)
	check_eq(brick.cell, Vector2i(0, 0))
	check(board.brick_position(brick.cell, brick.footprint(), 0).is_equal_approx(pos))


func test_shrink_keeps_bricks_on_the_board() -> void:
	board.add_brick(Brick.new(BrickType.named("1x1"), Color.RED), Vector2i(3, 8), 0)
	check(board.edge_is_built_on())
	check(not board.shrink())
	check_eq(board.size, 16)
	board.bricks[0].cell = Vector2i(4, 8)
	check(board.shrink())
	check_eq(board.size, 8)
	check_eq(board.bricks[0].cell, Vector2i(0, 4))
	check(not board.can_shrink())
	check(not board.shrink())


func test_grow_stops_at_max() -> void:
	while board.grow():
		pass
	check_eq(board.size, Baseplate.MAX_SIZE)
	check(not board.can_grow())
	check(not board.grow())
	check_eq(board.size, Baseplate.MAX_SIZE)


func test_nothing_goes_on_a_tile() -> void:
	board.add_brick(Brick.new(BrickType.named("2x2 tile"), Color.RED), Vector2i(2, 2), 0)
	check(not board.can_place(Vector2i(2, 2), Vector2i.ONE, 1))
	board.add_brick(Brick.new(BrickType.named("2x2 plate"), Color.RED), Vector2i(4, 2), 0)
	check(board.can_place(Vector2i(4, 2), Vector2i(1, 2), 1))
	check(not board.can_place(Vector2i(3, 2), Vector2i(2, 2), 1))


func test_slope_studs_follow_its_turn() -> void:
	var slope := BrickType.named("2x2 slope")
	check_eq(slope.studs, [Vector2i(0, 1), Vector2i(1, 1)] as Array[Vector2i])
	var brick := Brick.new(slope, Color.RED)
	board.add_brick(brick, Vector2i(4, 4), 0)
	check_eq(brick.stud_cells(), [Vector2i(4, 5), Vector2i(5, 5)] as Array[Vector2i])
	check(board.can_place(Vector2i(4, 5), Vector2i(2, 1), 3))
	check(not board.can_place(Vector2i(4, 4), Vector2i(2, 1), 3))
	# a quarter turn takes +z to +x
	brick.turns = 1
	var cells := brick.stud_cells()
	cells.sort()
	check_eq(cells, [Vector2i(5, 4), Vector2i(5, 5)] as Array[Vector2i])
	brick.turns = 2
	cells = brick.stud_cells()
	cells.sort()
	check_eq(cells, [Vector2i(4, 4), Vector2i(5, 4)] as Array[Vector2i])


func test_turned_long_brick_studs_cover_footprint() -> void:
	for turns in 4:
		var brick := Brick.new(BrickType.named("2x6"), Color.RED, turns)
		brick.cell = Vector2i(3, 3)
		var area := Rect2i(brick.cell, brick.footprint())
		var cells := brick.stud_cells()
		check_eq(cells.size(), 12)
		for c in cells:
			check(area.has_point(c), "turn %d: %s outside %s" % [turns, c, area])
		brick.free()


# Godot draws the front of clockwise triangles.
# The generated slope must face out like a BoxMesh does.
func test_slope_faces_outwards() -> void:
	var arrays := BrickType.named("2x2 slope").mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var box := BoxMesh.new().surface_get_arrays(0)
	var bi: PackedInt32Array = box[Mesh.ARRAY_INDEX]
	var bv: PackedVector3Array = box[Mesh.ARRAY_VERTEX]
	var bn: PackedVector3Array = box[Mesh.ARRAY_NORMAL]
	var box_sign := signf((bv[bi[1]] - bv[bi[0]]).cross(bv[bi[2]] - bv[bi[0]]).dot(bn[bi[0]]))
	var count := indices.size() if indices.size() else verts.size()
	var bad := 0
	for k in range(0, count, 3):
		var i := [k, k + 1, k + 2]
		if not indices.is_empty():
			i = [indices[k], indices[k + 1], indices[k + 2]]
		var face := (verts[i[1]] - verts[i[0]]).cross(verts[i[2]] - verts[i[0]])
		if face.length() > 1e-12 and signf(face.dot(normals[i[0]])) != box_sign:
			bad += 1
	check_eq(bad, 0)
	var sloped := 0
	var bottom := 0
	for k in range(0, count, 3):
		var n: Vector3 = normals[indices[k]]
		if absf(n.y) > 0.1 and absf(n.y) < 0.9:
			sloped += 1
		if n.y < -0.9:
			bottom += 1
	check(sloped >= 2, "no sloped faces")
	check(bottom >= 2, "no bottom")


func test_loosened_by_follows_support() -> void:
	var one := BrickType.named("1x1")
	var wide := BrickType.named("1x4")
	# two pillars with a bridge across, and a brick on top of the bridge
	var left := Brick.new(one, Color.RED)
	var right := Brick.new(one, Color.RED)
	var bridge := Brick.new(wide, Color.RED, 1)
	var top := Brick.new(one, Color.RED)
	var lone := Brick.new(one, Color.RED)
	board.add_brick(left, Vector2i(0, 0), 0)
	board.add_brick(right, Vector2i(3, 0), 0)
	board.add_brick(bridge, Vector2i(0, 0), 3)
	board.add_brick(top, Vector2i(1, 0), 6)
	board.add_brick(lone, Vector2i(8, 8), 0)
	check_eq(board.loosened_by(left), [left] as Array[Brick])
	check_eq(board.loosened_by(bridge), [bridge, top] as Array[Brick])
	check_eq(board.loosened_by(lone), [lone] as Array[Brick])
