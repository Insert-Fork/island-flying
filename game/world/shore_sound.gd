extends Node
## The sea, louder the lower you are. It's heard everywhere because there's water all around.

## Height where you stop hearing it, in metres.
@export var highest: float = 90.0
@export var volume: float = 0.35

@onready var _sea: AudioStreamPlayer = Sounds.loop("sea")


func _ready() -> void:
	add_child(_sea)
	_sea.play()


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		_sea.volume_linear = volume * clampf(1.0 - camera.global_position.y / highest, 0.0, 1.0)
