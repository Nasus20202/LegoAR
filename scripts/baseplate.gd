class_name Baseplate
extends StaticBody3D

# Square board that starts at 16x16 studs and can be resized from 8x8 to 48x48.
# Grid cells go from (0, 0) to (size - 1, size - 1), levels are counted in plates.

const START_SIZE := 16
const MIN_SIZE := 8
const MAX_SIZE := 48
const GROW := 4
const COLOR := Color("4b9f4a")

var size := START_SIZE
var bricks: Array[Brick] = []

var _shape := BoxShape3D.new()
var _body := MeshInstance3D.new()
var _studs := MultiMeshInstance3D.new()


func _ready() -> void:
	var col := CollisionShape3D.new()
	col.shape = _shape
	col.position.y = Lego.PLATE / 2
	add_child(col)

	_body.material_override = Lego.material(COLOR)
	add_child(_body)

	# Up to 2304 studs, so they're drawn as one multimesh instead of being merged into the board.
	_studs.multimesh = MultiMesh.new()
	_studs.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_studs.multimesh.mesh = Lego.stud()
	_studs.material_override = Lego.material(COLOR)
	add_child(_studs)

	add_child(_make_table())
	_build()


func can_grow() -> bool:
	return size + 2 * GROW <= MAX_SIZE


func can_shrink() -> bool:
	return size - 2 * GROW >= MIN_SIZE


func edge_is_built_on() -> bool:
	var inner := Rect2i(GROW, GROW, size - 2 * GROW, size - 2 * GROW)
	for b in bricks:
		if not inner.encloses(Rect2i(b.cell, b.footprint())):
			return true
	return false


# Adds GROW studs on every side. Bricks stay where they are, but their cells shift.
func grow() -> bool:
	if not can_grow():
		return false
	_resize(GROW)
	return true


func shrink() -> bool:
	if not can_shrink() or edge_is_built_on():
		return false
	_resize(-GROW)
	return true


func _resize(per_side: int) -> void:
	size += 2 * per_side
	for b in bricks:
		b.cell += Vector2i(per_side, per_side)
	_build()


func cell_at(local_pos: Vector3) -> Vector2i:
	var half := size / 2.0
	return Vector2i(floori(local_pos.x / Lego.STUD + half), floori(local_pos.z / Lego.STUD + half))


# Bricks rest on top of the highest brick under them.
func level_at(cell: Vector2i, footprint: Vector2i) -> int:
	var area := Rect2i(cell, footprint)
	var level := 0
	for b in bricks:
		if area.intersects(Rect2i(b.cell, b.footprint())):
			level = maxi(level, b.top())
	return level


# A brick can go on a level if every cell it covers on the bricks right under it has a stud,
# so nothing sits on a tile or the sloped part of a slope.
func can_place(cell: Vector2i, footprint: Vector2i, level: int) -> bool:
	var area := Rect2i(cell, footprint)
	for b in bricks:
		if b.top() != level:
			continue
		var under := area.intersection(Rect2i(b.cell, b.footprint()))
		if not under.has_area():
			continue
		var studs := b.stud_cells()
		for x in range(under.position.x, under.end.x):
			for z in range(under.position.y, under.end.y):
				if Vector2i(x, z) not in studs:
					return false
	return true


# The brick and every brick that only it held up, directly or through others.
# A brick resting on something else too stays put, like a bridge with one pillar left.
func loosened_by(brick: Brick) -> Array[Brick]:
	var loose: Array[Brick] = [brick]
	var changed := true
	while changed:
		changed = false
		for b in bricks:
			if b in loose or b.level == 0:
				continue
			var held := false
			var area := Rect2i(b.cell, b.footprint())
			for s in bricks:
				if s in loose or s.top() != b.level:
					continue
				if area.intersects(Rect2i(s.cell, s.footprint())):
					held = true
					break
			if not held:
				loose.append(b)
				changed = true
	return loose


func brick_position(cell: Vector2i, footprint: Vector2i, level: int) -> Vector3:
	var center := Vector2(cell) + Vector2(footprint) / 2.0 - Vector2(size, size) / 2.0
	return Vector3(center.x * Lego.STUD, (level + 1) * Lego.PLATE, center.y * Lego.STUD)


func add_brick(brick: Brick, cell: Vector2i, level: int) -> void:
	brick.cell = cell
	brick.level = level
	brick.position = brick_position(cell, brick.footprint(), level)
	add_child(brick)
	bricks.append(brick)


func _build() -> void:
	var width := size * Lego.STUD
	_shape.size = Vector3(width, Lego.PLATE, width)
	_body.mesh = Lego.box_body(Vector3(width, Lego.PLATE, width))
	var cells := Lego.all_cells(Vector2i(size, size))
	_studs.multimesh.instance_count = cells.size()
	for i in cells.size():
		var pos := Lego.stud_position(Vector2i(size, size), cells[i], Lego.PLATE)
		_studs.multimesh.set_instance_transform(i, Transform3D(Basis(), pos))


# Invisible floor in place of the real table, so falling bricks land on it and cast shadows.
func _make_table() -> StaticBody3D:
	var table := StaticBody3D.new()
	table.collision_layer = 2
	var col := CollisionShape3D.new()
	col.shape = WorldBoundaryShape3D.new()
	table.add_child(col)

	var mat := StandardMaterial3D.new()
	mat.shadow_to_opacity = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var shadows := MeshInstance3D.new()
	shadows.mesh = PlaneMesh.new()
	# room for the biggest board and the bricks that fall off it
	shadows.mesh.size = Vector2(2, 2)
	shadows.material_override = mat
	shadows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	table.add_child(shadows)
	return table
