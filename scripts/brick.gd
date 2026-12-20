class_name Brick
extends RigidBody3D

# Placed bricks are frozen. They only become real physics bodies when the build is knocked down.

const DEBRIS_LAYER := 4

var type: BrickType
var color: Color
# quarter turns around the vertical axis, 0 to 3
var turns: int
var cell: Vector2i
var level: int

var _mesh := MeshInstance3D.new()


func _init(type_: BrickType, color_: Color, turns_ := 0) -> void:
	type = type_
	turns = turns_ % 4
	freeze = true
	freeze_mode = FREEZE_MODE_STATIC
	mass = 0.002 * type.size.x * type.size.y * type.plates

	var col := CollisionShape3D.new()
	col.shape = type.shape
	col.position = type.shape_offset
	add_child(col)

	_mesh.mesh = type.mesh
	add_child(_mesh)
	rotation.y = turns * PI / 2
	paint(color_)


func footprint() -> Vector2i:
	return BrickType.footprint(type, turns)


func stud_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var fp := footprint()
	var turn := Basis(Vector3.UP, turns * PI / 2)
	var centre := (Vector2(type.size) - Vector2.ONE) / 2.0
	var turned_centre := (Vector2(fp) - Vector2.ONE) / 2.0
	for stud in type.studs:
		var p := turn * Vector3(stud.x - centre.x, 0, stud.y - centre.y)
		cells.append(cell + Vector2i(roundi(p.x + turned_centre.x), roundi(p.z + turned_centre.y)))
	return cells


func top() -> int:
	return level + type.plates


func paint(c: Color) -> void:
	color = c
	_mesh.material_override = Lego.material(c)


func highlight(on: bool) -> void:
	_mesh.material_override = Lego.material(color.lightened(0.4) if on else color)


func knock_down(impulse: Vector3, offset := Vector3.INF) -> void:
	collision_layer = DEBRIS_LAYER
	collision_mask = 1 | 2 | DEBRIS_LAYER
	contact_monitor = true
	max_contacts_reported = 1
	body_entered.connect(_on_hit)
	freeze = false
	if offset == Vector3.INF:
		offset = Vector3(randf() - 0.5, 0.5, randf() - 0.5) * Lego.STUD
	apply_impulse(impulse, offset)
	get_tree().create_timer(8.0).timeout.connect(queue_free)


func _on_hit(_body: Node) -> void:
	if linear_velocity.length() > 0.15:
		Sfx.play("knock")
