class_name Brick
extends RigidBody3D

# Placed bricks are frozen. They only become real physics bodies when the build is knocked down.

const DEBRIS_LAYER := 4

var type: BrickType
var color: Color
var rotated: bool
var cell: Vector2i
var level: int

var _mesh := MeshInstance3D.new()


func _init(type_: BrickType, color_: Color, rotated_: bool) -> void:
	type = type_
	rotated = rotated_
	freeze = true
	freeze_mode = FREEZE_MODE_STATIC
	mass = 0.002 * type.size.x * type.size.y * type.plates

	var col := CollisionShape3D.new()
	col.shape = type.shape
	col.position.y = type.shape.size.y / 2
	add_child(col)

	_mesh.mesh = type.mesh
	add_child(_mesh)
	if rotated:
		rotation.y = PI / 2
	paint(color_)


func footprint() -> Vector2i:
	if rotated:
		return Vector2i(type.size.y, type.size.x)
	return type.size


func top() -> int:
	return level + type.plates


func paint(c: Color) -> void:
	color = c
	_mesh.material_override = Lego.material(c)


func highlight(on: bool) -> void:
	_mesh.material_override = Lego.material(color.lightened(0.4) if on else color)


func knock_down(impulse: Vector3) -> void:
	collision_layer = DEBRIS_LAYER
	collision_mask = 1 | 2 | DEBRIS_LAYER
	contact_monitor = true
	max_contacts_reported = 1
	body_entered.connect(_on_hit)
	freeze = false
	apply_impulse(impulse, Vector3(randf() - 0.5, 0.5, randf() - 0.5) * Lego.STUD)
	get_tree().create_timer(8.0).timeout.connect(queue_free)


func _on_hit(_body: Node) -> void:
	if linear_velocity.length() > 0.15:
		Sfx.play("knock")
