class_name BrickType

# size is in studs, height in plates (a normal brick is 3 plates high)
var name: String
var size: Vector2i
var plates: int
var mesh: ArrayMesh
var shape := BoxShape3D.new()

static var all: Array[BrickType] = [
	BrickType.new("1x1", Vector2i(1, 1), 3),
	BrickType.new("1x2", Vector2i(1, 2), 3),
	BrickType.new("1x4", Vector2i(1, 4), 3),
	BrickType.new("2x2", Vector2i(2, 2), 3),
	BrickType.new("2x4", Vector2i(2, 4), 3),
	BrickType.new("1x2 plate", Vector2i(1, 2), 1),
	BrickType.new("2x2 plate", Vector2i(2, 2), 1),
	BrickType.new("2x4 plate", Vector2i(2, 4), 1),
]


func _init(name_: String, size_: Vector2i, plates_: int) -> void:
	name = name_
	size = size_
	plates = plates_
	mesh = Lego.make_mesh(size, plates)
	shape.size = Vector3(size.x * Lego.STUD - Lego.GAP, plates * Lego.PLATE, size.y * Lego.STUD - Lego.GAP)
