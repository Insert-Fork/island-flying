class_name FlightReadout
extends Label
## Shows the speed, height, throttle, flaps and brakes of a plane.

@export var plane: SmallPlane


func _process(_delta: float) -> void:
	text = "%d km/h    %d m    Throttle %d%%" % [
		roundi(plane.speed() * 3.6),
		maxi(roundi(plane.global_position.y), 0),
		roundi(plane.throttle * 100.0),
	]
	if plane.flaps > 0.0:
		text += "    Flaps %d%%" % roundi(plane.flaps_now * 100.0)
	if plane.brake > 0.1 and plane.is_on_ground():
		text += "    Brakes"
