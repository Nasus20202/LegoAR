class_name Effects


# Small burst of cubes, used when a brick is placed, removed or painted.
static func puff(parent: Node3D, pos: Vector3, color: Color, amount := 10, speed := 0.15) -> void:
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * Lego.STUD * 0.2
	cube.material = StandardMaterial3D.new()
	cube.material.vertex_color_use_as_albedo = true

	var p := CPUParticles3D.new()
	p.mesh = cube
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = 0.6
	p.spread = 70.0
	p.direction = Vector3.UP
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -0.8, 0)
	p.color = color.lightened(0.25)
	p.position = pos
	parent.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


# A bright streak flying from one point to another, like a bullet's tracer. Waits until it lands.
static func tracer(parent: Node3D, from: Vector3, to: Vector3, speed: float) -> void:
	var length := Lego.STUD * 3
	var streak := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0012
	mesh.bottom_radius = 0.0012
	mesh.height = length
	mesh.radial_segments = 6
	mesh.rings = 0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("fff1a8")
	mesh.material = mat
	streak.mesh = mesh
	streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(streak)

	var dir := (to - from).normalized()
	# the cylinder is along y; turn it to point along the shot
	var basis := Basis()
	if absf(dir.dot(Vector3.UP)) < 0.999:
		basis = Basis(Quaternion(Vector3.UP, dir))
	streak.global_transform = Transform3D(basis, from)
	var tween := streak.create_tween()
	tween.tween_property(streak, "global_position", to, maxf(from.distance_to(to) / speed, 0.01))
	await tween.finished
	streak.queue_free()
