class_name Builder
extends Node

# Everything you can do to the bricks on the board.

enum Mode { BUILD, REMOVE, PAINT }

const MAX_LEVEL := 60

var board: Baseplate
var mode := Mode.BUILD
var type: BrickType = BrickType.all[4]
var color: Color = Lego.COLORS[0]
var rotated := false

var _ghost := MeshInstance3D.new()
var _ghost_cell: Vector2i
var _ghost_level := -1
var _target: Brick
var _history: Array[Brick] = []


func _ready() -> void:
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func set_board(b: Baseplate) -> void:
	board = b
	_history.clear()
	_target = null
	if _ghost.get_parent():
		_ghost.get_parent().remove_child(_ghost)
	if board:
		board.add_child(_ghost)


# ray comes from ARView.screen_to_ray()
func aim(ray: Dictionary) -> void:
	_ghost.hide()
	_ghost_level = -1
	_set_target(null)
	if board == null or ray.is_empty():
		return

	var from: Vector3 = ray.origin
	var query := PhysicsRayQueryParameters3D.create(from, from + ray.direction * 5.0, 1)
	var hit := board.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return

	if mode == Mode.BUILD:
		_aim_ghost(hit.position, hit.normal)
	elif hit.collider is Brick:
		_set_target(hit.collider)


func act() -> void:
	match mode:
		Mode.BUILD:
			if _ghost_level >= 0:
				var brick := Brick.new(type, color, rotated)
				board.add_brick(brick, _ghost_cell, _ghost_level)
				_history.append(brick)
				Sfx.play("place")
				Effects.puff(board, brick.position, color)
		Mode.REMOVE:
			if _target:
				_remove(_target)
		Mode.PAINT:
			if _target and _target.color != color:
				_target.paint(color)
				_target.highlight(true)
				Sfx.play("paint")
				Effects.puff(board, _target.position, color)


func undo() -> void:
	while not _history.is_empty():
		var brick: Brick = _history.pop_back()
		if brick in board.bricks:
			_remove(brick)
			return


func knock_down() -> void:
	if board == null or board.bricks.is_empty():
		return
	for brick in board.bricks:
		var dir := (brick.global_position - board.global_position).normalized()
		dir = (dir + board.global_basis.y * randf_range(0.8, 1.6)).normalized()
		brick.knock_down(dir * brick.mass * randf_range(0.6, 1.2))
	board.bricks.clear()
	_history.clear()
	_target = null
	Sfx.play("demolish")
	Effects.puff(board, Vector3.ZERO, Color.WHITE, 40, 0.5)


func _aim_ghost(point: Vector3, normal: Vector3) -> void:
	var footprint := Vector2i(type.size.y, type.size.x) if rotated else type.size
	# move a bit off the surface so hitting the side of a brick picks the cell next to it
	var cell := board.cell_at(board.to_local(point + normal * Lego.STUD * 0.3))
	cell -= Vector2i((Vector2(footprint) - Vector2.ONE) / 2)
	cell = cell.clamp(Vector2i.ZERO, Vector2i(Baseplate.SIZE, Baseplate.SIZE) - footprint)

	var level := board.level_at(cell, footprint)
	if level + type.plates > MAX_LEVEL:
		return
	_ghost_cell = cell
	_ghost_level = level
	_ghost.mesh = type.mesh
	_ghost.material_override = Lego.material(color, true)
	_ghost.position = board.brick_position(cell, footprint, level)
	_ghost.rotation.y = PI / 2 if rotated else 0.0
	_ghost.show()


func _remove(brick: Brick) -> void:
	board.bricks.erase(brick)
	if brick == _target:
		_target = null
	Sfx.play("remove")
	Effects.puff(board, brick.position, brick.color)
	brick.queue_free()


func _set_target(brick: Brick) -> void:
	if is_instance_valid(_target):
		_target.highlight(false)
	_target = brick
	if _target:
		_target.highlight(true)
