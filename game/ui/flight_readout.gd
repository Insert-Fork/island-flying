class_name FlightReadout
extends Label
## Shows the speed, height, throttle, flaps and brakes of a plane.

@export var plane: SmallPlane
## The dials in the cockpit say the same, so it hides there.
@export var camera: ChaseCamera


func _process(_delta: float) -> void:
	visible = camera.view != ChaseCamera.View.COCKPIT
	# In the air it's the speed through the air, which is the one that keeps you up.
	var speed: float = plane.linear_velocity.length() if plane.is_on_ground() else plane.speed()
	text = "%d km/h    %d m    Throttle %d%%" % [
		roundi(speed * 3.6),
		maxi(roundi(plane.global_position.y), 0),
		roundi(plane.throttle * 100.0),
	]
	if plane.flaps > 0.0:
		text += "    Flaps %d%%" % roundi(plane.flaps_now * 100.0)
	if plane.brake > 0.1 and plane.is_on_ground():
		text += "    Brakes"
