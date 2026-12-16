extends GdUnitTestSuite
## Starts on the final approach and checks that the plane comes down to the runway.

const KNOT: float = 0.514444

var _main: Node3D
var _plane: SmallPlane
var _deliveries: Deliveries


func before_test() -> void:
	_main = auto_free(load("res://game/main.tscn").instantiate())
	add_child(_main)
	_plane = _main.get_node("Plane")
	_deliveries = _main.get_node("Deliveries")
	for i: int in 3:
		await get_tree().physics_frame


func test_the_numbers_in_the_file_keep_it_steady() -> void:
	var data: Dictionary = AircraftData.read("res://game/aircraft/trainer/aircraft.json")
	var numbers: Dictionary = data["approach"]
	var lab: FlightLab = FlightLab.new(FlightModel.new(data))
	assert_bool(lab.balance(float(numbers["knots"]) * KNOT, numbers["throttle"], numbers["flaps"])).is_true()
	assert_float(rad_to_deg(lab.path)).is_equal_approx(-float(numbers["path_deg"]), 0.2)
	assert_float(lab.stick).is_equal_approx(numbers["trim"], 0.02)
	assert_float(rad_to_deg(lab.angle)).is_equal_approx(numbers["angle_deg"], 0.2)


func test_l_starts_on_the_way_down_to_the_runway() -> void:
	_deliveries.state = Deliveries.State.CARRYING
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = KEY_L
	event.pressed = true
	_main._unhandled_input(event)
	assert_int(_deliveries.state).is_equal(Deliveries.State.OFFERED)
	var runway: Runway = _main.find_child("HomeRunway")
	var start: Vector3 = runway.to_local(_plane.global_position)
	assert_float(absf(start.x)).is_less(1.0)
	assert_float(absf(start.z)).is_greater(runway.length * 0.5 + 1000.0)
	# Nobody touches anything for a while, and it keeps coming down the same path.
	for i: int in 15 * 120:
		await get_tree().physics_frame
	var now: Vector3 = runway.to_local(_plane.global_position)
	var flown: float = absf(start.z) - absf(now.z)
	assert_float(flown).is_greater(350.0)
	assert_float(start.y - now.y).is_between(flown * 0.02, flown * 0.09)
	assert_float(absf(now.x)).is_less(60.0)
	assert_float(_plane.indicated_knots()).is_between(57.0, 74.0)
	assert_bool(_plane.is_broken).is_false()


func test_every_way_down_is_clear_and_lands_into_the_wind() -> void:
	for called: String in ["HomeRunway", "SummitRunway"]:
		var runway: Runway = _main.find_child(called)
		for wind: Vector3 in [-runway.global_basis.z, runway.global_basis.z]:
			var touch: Transform3D = runway.touchdown(wind * 5.0, 100.0)
			assert_float(wind.dot(-touch.basis.z)).is_less(0.0)
			for away: float in range(150, 1853, 50):
				var place: Vector3 = touch.origin + touch.basis.z * away
				var path: float = touch.origin.y + away * tan(deg_to_rad(3.0))
				# On the path there's always room between the ground and the wheels.
				assert_float(_ground_below(place)).override_failure_message(
					"%s is blocked %d m away" % [called, away]).is_less(path - 3.0)


func _ground_below(place: Vector3) -> float:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		Vector3(place.x, 1000.0, place.z), Vector3(place.x, -100.0, place.z))
	ray.exclude = [_plane.get_rid()]
	var hit: Dictionary = _main.get_world_3d().direct_space_state.intersect_ray(ray)
	return (hit["position"] as Vector3).y if not hit.is_empty() else -100.0
