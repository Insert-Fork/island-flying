class_name FlightReadout
extends Label
## Shows the speed, height, throttle, flaps and brakes of a plane.

@export var plane: SmallPlane
## The dials in the cockpit say the same, so it hides there.
@export var camera: ChaseCamera


func _process(_delta: float) -> void:
	visible = camera.view != ChaseCamera.View.COCKPIT
	# In the air it's the speed on the dial, which is the one that keeps you up.
	var knots: float = plane.linear_velocity.length() / 0.514444 if plane.is_on_ground() else plane.indicated_knots()
	text = "%d kt    %d ft    Throttle %d%%" % [
		roundi(knots),
		maxi(roundi(plane.global_position.y / 0.3048), 0),
		roundi(plane.throttle * 100.0),
	]
	if absf(plane.trim) > 0.01:
		text += "    Trim %+d%%" % roundi(plane.trim * 100.0)
	if plane.flaps > 0.0:
		text += "    Flaps %d%%" % roundi(plane.flaps_now * 100.0)
	if plane.brake > 0.1 and plane.is_on_ground():
		text += "    Brakes"
	if not plane.model.engine.is_running():
		text += "    Engine off"
