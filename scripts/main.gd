extends Control

# No camera on desktop, so there we replay a recorded table from PocketAR's sample instead.
const FIXTURE := "res://fixtures/table.jsonl"

const MODE_HINTS: Array[String] = [
	"Aim with the crosshair and tap Place, or tap where the brick goes.",
	"Aim at a brick and tap Remove.",
	"Pick a colour, then aim at a brick and tap Paint.",
	"Aim the crosshair at a brick and tap Fire. What it held up falls too.",
]
const ACT_LABELS: Array[String] = ["Place", "Remove", "Paint", "Fire"]
const ACT_COLORS: Array[Color] = [Color("f2cd37"), Color("c91a09"), Color("0055bf"), Color("fe8a18")]

var ar: ARView
var planes: ARPlaneVisualizer
var anchor: ARAnchorTracker
var board: Baseplate
var board_root: Node3D
var pointer := Vector2.INF
var ui_scale := 1.0
var crosshair := Crosshair.new()
var _hint_id := 0
var _strip_drag := 0.0
var _brick_buttons: Array[Button] = []

@onready var builder: Builder = $Builder
@onready var hud: MarginContainer = $HUD
@onready var status: Label = %Status


func _ready() -> void:
	# ARCore delivers camera frames at 30 fps; rendering faster only redraws the same frame.
	Engine.max_fps = 30
	_setup_hud()
	_start_ar()


func _start_ar() -> void:
	ar = preload("res://addons/pocketar/ar_view.tscn").instantiate()
	ar.plane_finding_mode = PocketAR.PLANE_FINDING_HORIZONTAL
	# Set before the view enters the tree: changing it later restarts the session.
	ar.camera_quality = PocketAR.BALANCED
	if OS.get_name() == "Android":
		ar.backend = ARView.Backend.ARCORE
	else:
		var replay := ScriptedARInterface.new()
		replay.load_fixture(FIXTURE)
		replay.advance_to(0)
		ar.backend = ARView.Backend.SCRIPTED
		ar.interface = replay
		ar.orientation_quarter_turns = 0

	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.6
	ar.environment = env

	ar.session_state_changed.connect(_update_status.unbind(1))
	ar.tracking_reason_changed.connect(_update_status.unbind(1))
	ar.session_generation_changed.connect(_on_new_session)
	add_child(ar)
	ar.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	crosshair.ui_scale = ui_scale
	crosshair.hide()
	ar.hud.add_child(crosshair)
	hud.reparent(ar.hud)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, 30, 0)
	sun.shadow_enabled = true
	# One split is enough for a 2 m shadow range.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 2.0
	ar.scene_root.add_child(sun)

	planes = ARPlaneVisualizer.new()
	planes.ar_view = ar
	ar.scene_root.add_child(planes)
	_update_status()


func _process(_delta: float) -> void:
	if board and pointer != Vector2.INF:
		builder.aim(ar.screen_to_ray(pointer))


# Touch shows up here as emulated mouse events, so this covers both phone and desktop.
# Buttons in the HUD get the event first.
func _unhandled_input(event: InputEvent) -> void:
	if ar == null or not (event is InputEventMouse):
		return
	pointer = ar.view_point(event.position)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		if board:
			builder.aim(ar.screen_to_ray(pointer))
			builder.act()
		else:
			_place_board(pointer)
		# A finger doesn't hover, so once it lifts the preview goes back to the crosshair.
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			pointer = ar.size / 2


func _update_board_size() -> void:
	%BoardSize.text = "%d×%d" % [board.size, board.size]
	%Bigger.disabled = not board.can_grow()
	%Smaller.disabled = not board.can_shrink()


# Shows a message in the status line for a moment.
func _hint(text: String, seconds := 3.0) -> void:
	_hint_id += 1
	var id := _hint_id
	_show_status(text)
	await get_tree().create_timer(seconds).timeout
	if id == _hint_id:
		_update_status()


func _update_undo() -> void:
	%Undo.disabled = not builder.can_undo()


func _act_at_crosshair() -> void:
	if board == null:
		return
	pointer = ar.size / 2
	builder.aim(ar.screen_to_ray(pointer))
	builder.act()
	if builder.mode == Builder.Mode.SHOOT:
		crosshair.kick()


func _set_mode(mode: Builder.Mode) -> void:
	builder.mode = mode
	%Act.text = ACT_LABELS[mode]
	var color := ACT_COLORS[mode]
	var text_color := UiTheme.INK if color.get_luminance() > 0.5 else Color.WHITE
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var fill := color.lightened(0.1) if state.begins_with("hover") else color
		var box := UiTheme.box(fill, 32 * ui_scale, 12 * ui_scale)
		box.shadow_color = Color(0, 0, 0, 0.35)
		box.shadow_size = roundi(6 * ui_scale)
		%Act.add_theme_stylebox_override(state, box)
	for state in ["font_color", "font_hover_color", "font_pressed_color",
			"font_hover_pressed_color", "font_focus_color"]:
		%Act.add_theme_color_override(state, text_color)
	%BrickRow.visible = mode == Builder.Mode.BUILD
	%Colors.visible = mode in [Builder.Mode.BUILD, Builder.Mode.PAINT]
	if board:
		_hint(MODE_HINTS[mode])


func _place_board(point: Vector2) -> void:
	var hits := ar.raycast(point, PocketAR.ALIGNMENT_MASK_HORIZONTAL_UPWARD)
	if hits.is_empty():
		return
	board = Baseplate.new()
	anchor = ar.create_anchor_from_hit(hits[0])
	if anchor:
		var node := ar.add_anchor_node(anchor)
		node.tracking_changed.connect(func(tracked: bool) -> void: node.visible = tracked)
		node.add_child(board)
		board_root = node
	else:
		ar.scene_root.add_child(board)
		board.global_transform = hits[0].pose
		board_root = board

	builder.set_board(board)
	# The board is anchored, so stop looking for more planes.
	ar.plane_finding_mode = PocketAR.PLANE_FINDING_DISABLED
	planes.hide()
	%Tools.show()
	%Act.show()
	crosshair.show()
	pointer = ar.size / 2
	_update_board_size()
	_update_undo()
	Sfx.play("baseplate")
	Effects.puff(board, Vector3.ZERO, Baseplate.COLOR, 30, 0.3)
	_update_status()
	_hint(MODE_HINTS[builder.mode])


func _remove_board() -> void:
	builder.set_board(null)
	if anchor:
		ar.remove_anchor(anchor)
		anchor = null
	if board_root:
		board_root.queue_free()
	board = null
	board_root = null
	ar.plane_finding_mode = PocketAR.PLANE_FINDING_HORIZONTAL
	planes.show()
	%Tools.hide()
	%Act.hide()
	crosshair.hide()
	_update_status()


# ARCore can restart the session, which drops all anchors.
func _on_new_session(_generation: int) -> void:
	if board:
		_remove_board()


func _update_status() -> void:
	var text := ""
	match ar.session_state:
		PocketAR.UNSUPPORTED:
			text = "This phone doesn't support ARCore."
		PocketAR.CHECKING, PocketAR.READY, PocketAR.INITIALIZING:
			text = "Starting the camera..."
		PocketAR.NEEDS_INSTALL, PocketAR.INSTALLING:
			text = "Install Google Play Services for AR, then tap Retry."
		PocketAR.PERMISSION_DENIED:
			text = "LegoAR needs the camera. Tap Retry."
		PocketAR.FAILED:
			text = "AR stopped working. Tap Retry."
		PocketAR.PAUSED:
			text = "Paused."
		PocketAR.TRACKING:
			if board == null:
				text = "Tap a table to put the baseplate down."
	match ar.tracking_reason:
		PocketAR.INSUFFICIENT_LIGHT:
			text = "It's too dark."
		PocketAR.EXCESSIVE_MOTION:
			text = "Move the phone more slowly."
		PocketAR.INSUFFICIENT_FEATURES:
			text = "Point the camera at something with more detail."
	_show_status(text)
	%Retry.visible = OS.get_name() == "Android" and ar.session_state in [
		PocketAR.NEEDS_INSTALL, PocketAR.PERMISSION_DENIED, PocketAR.FAILED]


# A centred label that wraps shrinks to its longest word, so give it the width of its text,
# up to the width of the screen.
func _show_status(text: String) -> void:
	status.text = text
	status.visible = text != ""
	if text == "":
		return
	var box := status.get_theme_stylebox("normal")
	var font := status.get_theme_font("font")
	var font_size := status.get_theme_font_size("font_size")
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	width += box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT) + 2
	var margins := hud.get_theme_constant("margin_left") + hud.get_theme_constant("margin_right")
	var room := hud.size.x - margins
	status.custom_minimum_size.x = minf(width, room)


# The app draws over the whole screen, under the selfie camera and the system bars too (see
# export_presets.cfg), so swiping the bars in doesn't resize the window and the AR view.
# Only the HUD keeps out of the camera cutout.
func _fit_hud() -> void:
	var margin := roundi(12 * ui_scale)
	var inset := {left = 0, top = 0, right = 0, bottom = 0}
	if OS.has_feature("mobile"):
		var screen := DisplayServer.screen_get_size()
		var safe := DisplayServer.get_display_safe_area()
		if safe.has_area():
			inset = {left = safe.position.x, top = safe.position.y,
				right = screen.x - safe.end.x, bottom = screen.y - safe.end.y}
	for side in inset:
		hud.add_theme_constant_override("margin_" + side, margin + maxi(0, inset[side]))


func _setup_hud() -> void:
	# Godot doesn't scale the UI by itself, so size it from the screen density.
	ui_scale = maxf(1.0, DisplayServer.screen_get_dpi() / 160.0)
	hud.theme = UiTheme.make(ui_scale)
	var pill := UiTheme.box(UiTheme.PANEL, 16 * ui_scale, 8 * ui_scale)
	status.add_theme_stylebox_override("normal", pill)
	_fit_hud()
	get_viewport().size_changed.connect(_fit_hud)

	%Build.pressed.connect(_set_mode.bind(Builder.Mode.BUILD))
	%Remove.pressed.connect(_set_mode.bind(Builder.Mode.REMOVE))
	%Paint.pressed.connect(_set_mode.bind(Builder.Mode.PAINT))
	%Shoot.pressed.connect(_set_mode.bind(Builder.Mode.SHOOT))
	%Act.pressed.connect(_act_at_crosshair)
	%Act.custom_minimum_size = Vector2(140, 60) * ui_scale
	%Act.add_theme_font_size_override("font_size", roundi(22 * ui_scale))
	%Rotate.pressed.connect(builder.rotate)
	%BoardMenu.toggled.connect(func(on: bool) -> void: %Board.visible = on)
	%Bigger.pressed.connect(_on_bigger)
	%Smaller.pressed.connect(_on_smaller)
	for b in [%Smaller, %Bigger]:
		b.custom_minimum_size = Vector2.ONE * 44 * ui_scale
	%Undo.pressed.connect(builder.undo)
	%KnockDown.pressed.connect(builder.knock_down)
	%NewBoard.pressed.connect(_on_move_board)
	%Retry.pressed.connect(func() -> void: Engine.get_singleton("PocketARPlugin").requestSession())
	builder.changed.connect(_update_undo)
	_set_mode(builder.mode)
	_setup_brick_picker()
	_setup_colors()


func _setup_brick_picker() -> void:
	var group := ButtonGroup.new()
	var buttons: Array[Button] = []
	for type in BrickType.all:
		var button := Button.new()
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = type == builder.type
		button.text = type.name
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.expand_icon = true
		button.custom_minimum_size = Vector2(76, 84) * ui_scale
		button.add_theme_font_size_override("font_size", roundi(12 * ui_scale))
		# The buttons take the touch, so the strip is scrolled from here. A drag isn't a pick.
		button.gui_input.connect(_on_strip_input)
		button.button_down.connect(func() -> void: _strip_drag = 0.0)
		button.pressed.connect(_on_brick_picked.bind(type))
		%Bricks.add_child(button)
		buttons.append(button)
	_brick_buttons = buttons
	var pictures := await Thumbnails.render(self, BrickType.all, roundi(96 * ui_scale))
	for i in pictures.size():
		if is_instance_valid(buttons[i]):
			buttons[i].icon = pictures[i]


func _on_bigger() -> void:
	builder.grow_board()
	_update_board_size()


func _on_smaller() -> void:
	if not builder.shrink_board():
		_hint("Clear the edge of the board first.")
	_update_board_size()


func _on_move_board() -> void:
	%BoardMenu.button_pressed = false
	_remove_board()


func _on_brick_picked(type: BrickType) -> void:
	if _strip_drag > 12 * ui_scale:
		_brick_buttons[BrickType.all.find(builder.type)].button_pressed = true
	else:
		builder.type = type


func _on_strip_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		%BrickScroll.scroll_horizontal -= roundi(event.relative.x)
		_strip_drag += absf(event.relative.x)


func _setup_colors() -> void:
	var group := ButtonGroup.new()
	for color in Lego.COLORS:
		var button := Button.new()
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = color == builder.color
		button.custom_minimum_size = Vector2.ONE * 40 * ui_scale
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			var box := StyleBoxFlat.new()
			box.bg_color = color
			box.set_corner_radius_all(roundi(20 * ui_scale))
			box.anti_aliasing = true
			if state.contains("pressed"):
				box.set_border_width_all(roundi(4 * ui_scale))
				box.border_color = Color.WHITE
			if state == "focus":
				box.draw_center = false
			button.add_theme_stylebox_override(state, box)
		button.pressed.connect(func() -> void: builder.color = color)
		%Colors.add_child(button)
