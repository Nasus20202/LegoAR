class_name Lego

# Real LEGO sizes in metres, scaled up 3x so bricks are easier to hit on a phone.
const STUD := 0.024
const PLATE := 0.0096
const STUD_RADIUS := 0.0072
const STUD_HEIGHT := 0.005
const GAP := 0.0006

const COLORS: Array[Color] = [
	Color("c91a09"),
	Color("0055bf"),
	Color("f2cd37"),
	Color("237841"),
	Color("f4f4f4"),
	Color("1b2a34"),
	Color("fe8a18"),
]

static var _materials := {}
static var _stud: CylinderMesh


# One stud. Its bottom is hidden inside the brick, so it has no cap there.
static func stud() -> CylinderMesh:
	if _stud == null:
		_stud = CylinderMesh.new()
		_stud.top_radius = STUD_RADIUS
		_stud.bottom_radius = STUD_RADIUS
		_stud.height = STUD_HEIGHT
		_stud.radial_segments = 16
		_stud.rings = 0
		_stud.cap_bottom = false
	return _stud


static func all_cells(size: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in size.x:
		for z in size.y:
			cells.append(Vector2i(x, z))
	return cells


static func stud_position(size: Vector2i, cell: Vector2i, height: float) -> Vector3:
	var x := (cell.x - (size.x - 1) / 2.0) * STUD
	var z := (cell.y - (size.y - 1) / 2.0) * STUD
	return Vector3(x, height + STUD_HEIGHT / 2, z)


# Body with studs on the given cells. The body's origin is at its bottom centre.
static func with_studs(
		body: Mesh, size: Vector2i, height: float, studs: Array[Vector2i]) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.append_from(body, 0, Transform3D())
	for cell in studs:
		st.append_from(stud(), 0, Transform3D(Basis(), stud_position(size, cell, height)))
	return st.commit()


static func box_body(size: Vector3) -> ArrayMesh:
	var box := BoxMesh.new()
	box.size = size
	var st := SurfaceTool.new()
	st.append_from(box, 0, Transform3D(Basis(), Vector3(0, size.y / 2, 0)))
	return st.commit()


static func round_body(radius: float, height: float) -> ArrayMesh:
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 32
	cyl.rings = 0
	var st := SurfaceTool.new()
	st.append_from(cyl, 0, Transform3D(Basis(), Vector3(0, height / 2, 0)))
	return st.commit()


# A convex side profile (z, y) pulled along x, like a slope seen from the side.
static func prism_body(profile: PackedVector2Array, width: float) -> ArrayMesh:
	var points := prism_points(profile, width)
	var centre := Vector3.ZERO
	for p in points:
		centre += p / points.size()
	var n := profile.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var j := (i + 1) % n
		var quad := [points[i], points[j], points[n + j], points[n + i]]
		_face(st, [quad[0], quad[1], quad[2]], centre)
		_face(st, [quad[0], quad[2], quad[3]], centre)
	var tris := Geometry2D.triangulate_polygon(profile)
	for side in [0, n]:
		for k in range(0, tris.size(), 3):
			var a := points[side + tris[k]]
			var b := points[side + tris[k + 1]]
			var c := points[side + tris[k + 2]]
			_face(st, [a, b, c], centre)
	# with_studs() merges this with indexed meshes, which drops the triangles of an unindexed one
	st.index()
	return st.commit()


static func prism_points(profile: PackedVector2Array, width: float) -> PackedVector3Array:
	var points := PackedVector3Array()
	for x in [-width / 2, width / 2]:
		for p in profile:
			points.append(Vector3(x, p.y, p.x))
	return points


# A flat triangle facing away from the centre. Godot draws the front of clockwise triangles.
static func _face(st: SurfaceTool, tri: Array, centre: Vector3) -> void:
	var normal: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
	var mid: Vector3 = (tri[0] + tri[1] + tri[2]) / 3
	if normal.dot(mid - centre) < 0:
		normal = -normal
	else:
		tri = [tri[0], tri[2], tri[1]]
	st.set_normal(normal)
	for v in tri:
		st.add_vertex(v)


static func material(color: Color, ghost := false) -> StandardMaterial3D:
	var key := [color, ghost]
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.3
		if ghost:
			mat.albedo_color.a = 0.5
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_materials[key] = mat
	return _materials[key]
