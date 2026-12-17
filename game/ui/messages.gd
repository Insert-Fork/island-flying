class_name Messages
extends Label
## Short messages for the player, such as how the landing was.

## How long a message stays, in seconds.
@export var stay: float = 5.0

var _left: float = 0.0


func _ready() -> void:
	modulate.a = 0.0


func _process(delta: float) -> void:
	_left -= delta
	modulate.a = move_toward(modulate.a, 1.0 if _left > 0.0 else 0.0, delta * 3.0)


## Shows a message. With `forever` it stays until the next one.
func say(message: String, forever: bool = false) -> void:
	text = message
	_left = INF if forever else stay


func clear() -> void:
	_left = 0.0
