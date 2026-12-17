extends Node3D
## A fishing boat that goes around slowly and moves with the waves.

## Size of the circle it makes, in metres. 0 stays where it is.
@export var circle: float = 120.0
## In metres per second.
@export var speed: float = 2.5

var _time: float = 0.0

@onready var _middle: Vector3 = position


func _ready() -> void:
	add_child(Props.make("Boat"))
	_time = fposmod(_middle.x * 0.37 + _middle.z * 0.11, 100.0)


func _process(delta: float) -> void:
	_time += delta
	var turn: float = _time * speed / circle if circle > 0.0 else 0.0
	position = _middle + Vector3(cos(turn), 0.0, sin(turn)) * circle
	position.y = _middle.y + 0.12 * sin(_time * 1.3)
	rotation = Vector3(0.04 * sin(_time * 1.1), PI - turn if circle > 0.0 else rotation.y, 0.07 * sin(_time * 0.9))
