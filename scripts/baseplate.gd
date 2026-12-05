class_name Baseplate
extends StaticBody3D

# 16x16 board. Grid cells go from (0, 0) to (15, 15), levels are counted in plates.

const SIZE := 16
const COLOR := Color("4b9f4a")

var bricks: Array[Brick] = []


func _ready() -> void:
	var col := CollisionShape3D.new()
	col.shape = BoxShape3D.new()
	col.shape.size = Vector3(SIZE * Lego.STUD, Lego.PLATE, SIZE * Lego.STUD)
	col.position.y = Lego.PLATE / 2
	add_child(col)

	var mesh := MeshInstance3D.new()
	mesh.mesh = Lego.make_mesh(Vector2i(SIZE, SIZE), 1)
	mesh.material_override = Lego.material(COLOR)
	add_child(mesh)

	add_child(_make_table())


func cell_at(local_pos: Vector3) -> Vector2i:
	return Vector2i(floori(local_pos.x / Lego.STUD + SIZE / 2.0), floori(local_pos.z / Lego.STUD + SIZE / 2.0))


# Bricks rest on top of the highest brick under them.
func level_at(cell: Vector2i, footprint: Vector2i) -> int:
	var area := Rect2i(cell, footprint)
	var level := 0
	for b in bricks:
		if area.intersects(Rect2i(b.cell, b.footprint())):
			level = maxi(level, b.top())
	return level


func brick_position(cell: Vector2i, footprint: Vector2i, level: int) -> Vector3:
	var center := Vector2(cell) + Vector2(footprint) / 2.0 - Vector2(SIZE, SIZE) / 2.0
	return Vector3(center.x * Lego.STUD, (level + 1) * Lego.PLATE, center.y * Lego.STUD)


func add_brick(brick: Brick, cell: Vector2i, level: int) -> void:
	brick.cell = cell
	brick.level = level
	brick.position = brick_position(cell, brick.footprint(), level)
	add_child(brick)
	bricks.append(brick)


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
	shadows.mesh.size = Vector2(1.5, 1.5)
	shadows.material_override = mat
	shadows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	table.add_child(shadows)
	return table
