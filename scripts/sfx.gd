extends Node

var _players := {}


func _ready() -> void:
	for sound in ["baseplate", "place", "remove", "paint", "knock", "demolish", "shoot"]:
		var player := AudioStreamPlayer.new()
		player.stream = load("res://assets/sounds/%s.wav" % sound)
		player.max_polyphony = 4
		add_child(player)
		_players[sound] = player


func play(sound: String) -> void:
	var player: AudioStreamPlayer = _players[sound]
	player.pitch_scale = randf_range(0.92, 1.08)
	player.play()


func buzz(ms: int) -> void:
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)
