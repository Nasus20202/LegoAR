class_name BrickType

# size is in studs, height in plates (a normal brick is 3 plates high)
# Studs are cells of the brick's own grid, before it's turned: (0, 0) to (size.x - 1, size.y - 1).

enum Kind { BRICK, TILE, SLOPE, ROUND }

var name: String
var size: Vector2i
var plates: int
var kind: Kind
var studs: Array[Vector2i]
var mesh: ArrayMesh
var shape: Shape3D
var shape_offset := Vector3.ZERO

static var all: Array[BrickType] = [
	BrickType.new("1x1", Vector2i(1, 1), 3),
	BrickType.new("1x2", Vector2i(1, 2), 3),
	BrickType.new("1x4", Vector2i(1, 4), 3),
	BrickType.new("1x6", Vector2i(1, 6), 3),
	BrickType.new("2x2", Vector2i(2, 2), 3),
	BrickType.new("2x4", Vector2i(2, 4), 3),
	BrickType.new("2x6", Vector2i(2, 6), 3),
	BrickType.new("1x2 plate", Vector2i(1, 2), 1),
	BrickType.new("2x2 plate", Vector2i(2, 2), 1),
	BrickType.new("2x4 plate", Vector2i(2, 4), 1),
	BrickType.new("4x4 plate", Vector2i(4, 4), 1),
	BrickType.new("1x2 tile", Vector2i(1, 2), 1, Kind.TILE),
	BrickType.new("2x2 tile", Vector2i(2, 2), 1, Kind.TILE),
	BrickType.new("1x2 slope", Vector2i(1, 2), 3, Kind.SLOPE),
	BrickType.new("2x2 slope", Vector2i(2, 2), 3, Kind.SLOPE),
	BrickType.new("1x1 round", Vector2i(1, 1), 3, Kind.ROUND),
	BrickType.new("2x2 round", Vector2i(2, 2), 3, Kind.ROUND),
]


static func named(n: String) -> BrickType:
	for t in all:
		if t.name == n:
			return t
	return null


static func footprint(t: BrickType, turns: int) -> Vector2i:
	return Vector2i(t.size.y, t.size.x) if turns % 2 else t.size


func _init(name_: String, size_: Vector2i, plates_: int, kind_ := Kind.BRICK) -> void:
	name = name_
	size = size_
	plates = plates_
	kind = kind_
	var box := Vector3(
		size.x * Lego.STUD - Lego.GAP, plates * Lego.PLATE, size.y * Lego.STUD - Lego.GAP)
	var body: ArrayMesh

	match kind:
		Kind.BRICK, Kind.TILE:
			body = Lego.box_body(box)
			shape = BoxShape3D.new()
			shape.size = box
			shape_offset.y = box.y / 2
		Kind.ROUND:
			body = Lego.round_body(box.x / 2, box.y)
			shape = CylinderShape3D.new()
			shape.radius = box.x / 2
			shape.height = box.y
			shape_offset.y = box.y / 2
		Kind.SLOPE:
			# Side view: full height over the back row, down to a thin lip at the front (-z).
			var back := box.z / 2
			var front := -box.z / 2
			var profile := PackedVector2Array([
				Vector2(front, 0), Vector2(back, 0), Vector2(back, box.y),
				Vector2(back - Lego.STUD, box.y), Vector2(front, Lego.PLATE / 3),
			])
			body = Lego.prism_body(profile, box.x)
			shape = ConvexPolygonShape3D.new()
			shape.points = Lego.prism_points(profile, box.x)

	match kind:
		Kind.TILE:
			studs = []
		Kind.SLOPE:
			for x in size.x:
				studs.append(Vector2i(x, size.y - 1))
		_:
			studs = Lego.all_cells(size)
	mesh = Lego.with_studs(body, size, box.y, studs)
