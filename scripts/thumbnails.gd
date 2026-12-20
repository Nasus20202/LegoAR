class_name Thumbnails

# Renders a small picture of each brick shape for the brick picker, one frame per shape.


static func render(parent: Node, types: Array[BrickType], px: int) -> Array[Texture2D]:
	var vp := SubViewport.new()
	vp.size = Vector2i(px, px)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.environment = Environment.new()
	cam.environment.background_mode = Environment.BG_CLEAR_COLOR
	cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color = Color.WHITE
	cam.environment.ambient_light_energy = 0.7
	vp.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 40, 0)
	vp.add_child(sun)
	var mesh := MeshInstance3D.new()
	mesh.material_override = Lego.material(UiTheme.ACCENT)
	vp.add_child(mesh)
	parent.add_child(vp)

	var pictures: Array[Texture2D] = []
	for type in types:
		mesh.mesh = type.mesh
		var aabb := type.mesh.get_aabb()
		var centre := aabb.get_center()
		cam.size = aabb.size.length() * 1.05
		cam.look_at_from_position(centre + Vector3(1.0, 1.1, 1.4).normalized() * 0.5, centre)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if not is_instance_valid(vp):
			return pictures
		var image := vp.get_texture().get_image()
		var ok := image != null and not image.is_empty()
		pictures.append(ImageTexture.create_from_image(image) if ok else null)
	vp.queue_free()
	return pictures
