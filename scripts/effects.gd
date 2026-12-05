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
