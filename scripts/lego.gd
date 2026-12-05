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


# Box with studs on top, origin at the bottom centre.
static func make_mesh(size: Vector2i, plates: int) -> ArrayMesh:
	var box := BoxMesh.new()
	box.size = Vector3(size.x * STUD - GAP, plates * PLATE, size.y * STUD - GAP)
	var stud := CylinderMesh.new()
	stud.top_radius = STUD_RADIUS
	stud.bottom_radius = STUD_RADIUS
	stud.height = STUD_HEIGHT
	stud.radial_segments = 16
	stud.rings = 0

	var st := SurfaceTool.new()
	st.append_from(box, 0, Transform3D(Basis(), Vector3(0, box.size.y / 2, 0)))
	for x in size.x:
		for z in size.y:
			var pos := Vector3((x - (size.x - 1) / 2.0) * STUD, box.size.y + STUD_HEIGHT / 2, (z - (size.y - 1) / 2.0) * STUD)
			st.append_from(stud, 0, Transform3D(Basis(), pos))
	return st.commit()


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
