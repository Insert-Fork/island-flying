extends Building
## A lighthouse with a beam that goes around at night.

## Turns per minute.
@export var turns: float = 6.0
## 0 in daylight, 1 at night.
var darkness: float = 0.0:
	set(value):
		darkness = value
		if _lamp != null:
			_lamp.visible = value > 0.05
			_lamp.light_energy = 12.0 * value

var _lamp: SpotLight3D


func _ready() -> void:
	super()
	add_to_group(&"night_lights")
	_lamp = SpotLight3D.new()
	_lamp.position.y = 18.3
	_lamp.spot_range = 900.0
	_lamp.spot_angle = 7.0
	_lamp.spot_attenuation = 0.6
	_lamp.light_color = Color(1.0, 0.93, 0.75)
	_lamp.rotation.x = deg_to_rad(-3.0)
	_lamp.visible = false
	add_child(_lamp)


func _process(delta: float) -> void:
	if _lamp.visible:
		_lamp.rotate_y(TAU * turns / 60.0 * delta)
