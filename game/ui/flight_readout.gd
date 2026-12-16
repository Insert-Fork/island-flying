class_name FlightReadout
extends Label
## Shows the speed, height and throttle of a plane.

@export var plane: SmallPlane


func _process(_delta: float) -> void:
	text = "%d km/h    %d m    Throttle %d%%" % [
		roundi(plane.speed() * 3.6),
		maxi(roundi(plane.global_position.y - 1.0), 0),
		roundi(plane.throttle * 100.0),
	]
