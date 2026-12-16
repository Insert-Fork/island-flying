extends GdUnitTestSuite
## Flies the plane without a player. Time runs faster here, but every physics step stays the same.

const HURRY: int = 10
const TICKS: int = 120
const STEP: float = 1.0 / TICKS
## Height of the plane's middle when its wheels touch the ground.
const PARKED_HEIGHT: float = 1.21

var _plane: SmallPlane


func before_test() -> void:
	Engine.time_scale = HURRY
	Engine.physics_ticks_per_second = TICKS * HURRY
	Engine.max_physics_steps_per_frame = 8 * HURRY
	var field: Node3D = auto_free(load("res://game/field/field.tscn").instantiate())
	add_child(field)
	_plane = auto_free(load("res://game/plane/plane.tscn").instantiate())


func after_test() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = TICKS
	Engine.max_physics_steps_per_frame = 8


func test_stays_put_without_power() -> void:
	_park()
	await _wait(3.0)
	assert_float(_plane.speed()).is_less(0.1)
	assert_float(_plane.position.y).is_equal_approx(PARKED_HEIGHT, 0.05)


func test_throttle_makes_it_faster() -> void:
	_park()
	_plane.throttle = 0.5
	await _wait(4.0)
	var half: float = _plane.speed()
	_plane.throttle = 1.0
	await _wait(4.0)
	assert_float(half).is_greater(3.0)
	assert_float(_plane.speed()).is_greater(half * 2.0)


func test_pitch_lifts_the_nose() -> void:
	_start_in_the_air()
	_plane.pitch = 0.5
	await _wait(0.7)
	assert_float(_nose_angle()).is_greater(5.0)


func test_roll_lowers_the_right_wing() -> void:
	_start_in_the_air()
	_plane.roll = 0.5
	await _wait(0.7)
	assert_float(_bank_angle()).is_greater(10.0)


func test_yaw_turns_the_nose_right() -> void:
	_start_in_the_air()
	_plane.yaw = 0.5
	await _wait(0.7)
	assert_float(-_plane.global_basis.z.x).is_greater(0.02)


func test_flies_level_when_you_let_go() -> void:
	_start_in_the_air()
	_plane.throttle = 0.45
	await _wait(30.0)
	assert_float(_plane.position.y).is_between(250.0, 350.0)
	assert_float(absf(_bank_angle())).is_less(5.0)


func test_wing_loses_lift_when_it_stalls() -> void:
	add_child(_plane)
	var wing: AeroSurface = _plane.get_node("LeftWing")
	var before: float = deg_to_rad(wing.stall_angle)
	var after: float = deg_to_rad(wing.stall_angle + wing.stall_softness)
	assert_float(wing.lift_at(after)).is_less(wing.lift_at(before) * 0.7)
	assert_float(wing.drag_at(after, wing.lift_at(after))).is_greater(
		wing.drag_at(before, wing.lift_at(before)))


func test_keys_move_the_controls() -> void:
	_park()
	var controls: PlayerControls = PlayerControls.new()
	_plane.add_child(controls)
	var keys: Array[Key] = [KEY_DOWN, KEY_RIGHT, KEY_D, KEY_W]
	for key: Key in keys:
		_press(key, true)
	await _wait(0.5)
	for key: Key in keys:
		_press(key, false)
	assert_float(_plane.pitch).is_greater(0.5)
	assert_float(_plane.roll).is_greater(0.5)
	assert_float(_plane.yaw).is_greater(0.5)
	assert_float(_plane.throttle).is_greater(0.1)
	await _wait(1.0)
	assert_float(_plane.pitch).is_equal(0.0)
	assert_float(_plane.throttle).is_greater(0.1)


func test_model_moves_with_the_controls() -> void:
	_start_in_the_air()
	var model: Node3D = _plane.get_node("Model")
	_plane.roll = 1.0
	_plane.pitch = 1.0
	_plane.yaw = 1.0
	_plane.throttle = 1.0
	await get_tree().process_frame
	await get_tree().process_frame
	# Back edges: positive Y is up and positive X is right, seen from the plane.
	assert_float(_back_edge(model, "RightAileron").y).is_greater(0.1)
	assert_float(_back_edge(model, "LeftAileron").y).is_less(-0.1)
	assert_float(_back_edge(model, "Elevator").y).is_greater(0.1)
	assert_float(_back_edge(model, "Rudder").x).is_greater(0.1)
	for part: String in ["PropellerModel", "LeftWheelModel", "RightWheelModel", "NoseWheelModel"]:
		assert_object(model.find_child(part)).override_failure_message("No %s" % part).is_not_null()


func test_it_can_be_put_back_between_two_steps() -> void:
	_start_in_the_air()
	await _wait(0.5)
	# The keyboard is read here, outside the physics.
	await get_tree().process_frame
	_plane.put_at(Transform3D(Basis.IDENTITY, Vector3(50.0, PARKED_HEIGHT, 100.0)))
	await _wait(0.5)
	assert_float(_plane.position.x).is_equal_approx(50.0, 0.5)
	assert_float(_plane.position.y).is_equal_approx(PARKED_HEIGHT, 0.1)


func test_gentle_landing_works_and_hard_one_breaks_the_plane() -> void:
	assert_bool(await _touch_down_at(1.0)).is_false()
	assert_float(_plane.position.y).is_equal_approx(PARKED_HEIGHT, 0.3)
	before_test()
	assert_bool(await _touch_down_at(6.0)).is_true()


func test_hitting_a_wing_breaks_the_plane() -> void:
	_plane.position = Vector3(0.0, 3.5, 0.0)
	_plane.rotation.z = deg_to_rad(80.0)
	_plane.linear_velocity = Vector3(0.0, -1.0, -30.0)
	add_child(_plane)
	await _wait(2.0)
	assert_bool(_plane.is_broken).is_true()


func test_brakes_stop_the_plane_sooner() -> void:
	var rolled: Array[float] = []
	for brake: float in [0.0, 1.0]:
		before_test()
		_plane.position = Vector3(0.0, PARKED_HEIGHT, 400.0)
		_plane.linear_velocity = Vector3(0.0, 0.0, -18.0)
		add_child(_plane)
		_plane.throttle = 0.06
		_plane.brake = brake
		await _wait(5.0)
		rolled.append(400.0 - _plane.position.z)
	assert_float(rolled[1]).is_less(rolled[0] * 0.6)


func test_flaps_let_it_fly_slower() -> void:
	add_child(_plane)
	var wing: AeroSurface = _plane.get_node("LeftWing")
	var angle: float = deg_to_rad(10.0)
	assert_float(wing.lift_at(angle, 0.0, 1.0)).is_greater(wing.lift_at(angle) * 1.3)


func test_the_nose_wheel_steers() -> void:
	_park()
	_plane.throttle = 0.35
	_plane.yaw = 1.0
	await _wait(3.0)
	assert_float(_heading().x).is_greater(0.3)


func test_crosswind_needs_a_different_approach() -> void:
	# To stay over the runway the nose points into the wind, so you have to straighten it to land.
	var aside: Array[float] = []
	for strength: float in [0.0, 7.0]:
		before_test()
		var wind: Wind = auto_free(Wind.new())
		wind.direction = 90.0
		wind.near_speed = strength
		wind.far_speed = strength
		add_child(wind)
		_plane.position = Vector3(0.0, 80.0, 400.0)
		_plane.linear_velocity = Vector3(0.0, 0.0, -32.0)
		_plane.throttle = 0.3
		_plane.flaps = 0.5
		add_child(_plane)
		for i: int in 12 * TICKS:
			_hold(60.0, 0.0)
			await _wait(STEP)
		assert_float(absf(_plane.position.x)).is_less(15.0)
		aside.append(_heading().x)
		wind.remove_from_group(&"wind")
	assert_float(absf(aside[0])).is_less(0.02)
	assert_float(aside[1]).is_less(-0.1)


func test_wind_is_the_same_for_everything() -> void:
	var wind: Wind = auto_free(Wind.new())
	add_child(wind)
	var place: Vector3 = Vector3(10.0, 100.0, 5.0)
	assert_vector(wind.at(place)).is_equal(wind.at(place))
	assert_float(wind.steady_at(place).length()).is_greater(wind.steady_at(Vector3(10.0, 0.0, 5.0)).length())


func test_you_hear_the_stall_before_it_comes() -> void:
	_start_in_the_air()
	var sound: PlaneSound = _plane.get_node("Sound")
	await _wait(1.0)
	assert_bool(sound.is_warning()).is_false()
	_plane.throttle = 0.0
	var warned_at: float = 0.0
	for i: int in 25 * TICKS:
		_plane.pitch = minf(_plane.pitch + 0.15 * STEP, 1.0) if _nose_angle() < 14.0 else 0.2
		await _wait(STEP)
		if sound.is_warning():
			warned_at = _plane.stall_closeness()
			break
	assert_float(warned_at).is_between(0.5, 1.3)


func test_the_engine_sounds_like_its_power() -> void:
	_start_in_the_air()
	var engine: AudioStreamPlayer = _plane.get_node("Sound/Engine")
	_plane.throttle = 0.1
	await _wait(10.0)
	var slow: float = engine.pitch_scale
	_plane.throttle = 1.0
	await _wait(10.0)
	assert_float(engine.pitch_scale).is_greater(slow * 1.3)


## Somebody with a keyboard can only pull the stick all the way.
func test_climbs_away_after_one_press() -> void:
	_park()
	_plane.throttle = 1.0
	while _plane.speed() < 30.0 and _plane.position.z > -400.0:
		await _wait(STEP)
	_plane.pitch = 1.0
	await _wait(2.0)
	_plane.pitch = 0.0
	var lowest: float = _plane.position.y
	for i: int in 25 * TICKS:
		await _wait(STEP)
		lowest = minf(lowest, _plane.position.y)
	assert_float(lowest).is_greater(5.0)
	assert_float(_plane.position.y).is_greater(50.0)


func test_takes_off_flies_a_circle_and_comes_back() -> void:
	_park()

	# Take off.
	_plane.throttle = 1.0
	while _plane.speed() < 27.0 and _plane.position.z > -400.0:
		await _wait(STEP)
	assert_float(_plane.position.z).override_failure_message("The runway is too short.").is_greater(0.0)
	for i: int in 60 * TICKS:
		_hold(80.0, 0.0)
		await _wait(STEP)
		if _plane.position.y > 75.0:
			break
	assert_float(_plane.position.y).is_greater(75.0)

	# Fly a circle to the right.
	_plane.throttle = 0.65
	var start: Vector3 = _plane.position
	var turned: float = 0.0
	var farthest: float = 0.0
	var before: Vector3 = _heading()
	for i: int in 90 * TICKS:
		_hold(80.0, 30.0)
		await _wait(STEP)
		turned -= before.signed_angle_to(_heading(), Vector3.UP)
		before = _heading()
		farthest = maxf(farthest, start.distance_to(_plane.position))
		if turned >= TAU:
			break
	assert_float(turned).override_failure_message("It didn't finish the circle.").is_greater_equal(TAU)
	assert_float(farthest).is_greater(200.0)
	assert_float(start.distance_to(_plane.position)).is_less(150.0)

	# Come back down, touch down gently and brake.
	var landings: Array[float] = []
	_plane.touched_down.connect(func(sink: float) -> void: landings.append(sink))
	_plane.throttle = 0.0
	_plane.flaps = 1.0
	for i: int in 120 * TICKS:
		_hold(PARKED_HEIGHT, 0.0)
		_plane.brake = 1.0 if _plane.is_on_ground() else 0.0
		await _wait(STEP)
		if _plane.speed() < 1.0:
			break
	assert_float(_plane.speed()).is_less(1.0)
	assert_array(landings).is_not_empty()
	assert_bool(_plane.is_broken).is_false()
	assert_float(_plane.position.y).is_equal_approx(PARKED_HEIGHT, 0.1)
	assert_float(_plane.global_basis.y.y).is_greater(0.99)


func _park() -> void:
	_plane.position = Vector3(0.0, PARKED_HEIGHT, 400.0)
	add_child(_plane)


func _start_in_the_air() -> void:
	_plane.position = Vector3(0.0, 300.0, 0.0)
	_plane.linear_velocity = Vector3(0.0, 0.0, -44.0)
	_plane.throttle = 0.6
	add_child(_plane)


## Comes down at this speed in metres per second, and says if the plane broke.
func _touch_down_at(sink: float) -> bool:
	_plane.position = Vector3(0.0, PARKED_HEIGHT + 0.3, 400.0)
	_plane.rotation.x = deg_to_rad(4.0)
	_plane.linear_velocity = Vector3(0.0, -sink, -24.0)
	add_child(_plane)
	_plane.brake = 1.0
	await _wait(5.0)
	return _plane.is_broken


func _wait(seconds: float) -> void:
	for i: int in roundi(seconds * TICKS):
		await get_tree().physics_frame


func _press(key: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)


## A very simple pilot: goes to a height and keeps the wings at an angle.
func _hold(height: float, bank: float) -> void:
	var climb: float = clampf((height - _plane.position.y) * 0.2, -2.0, 5.0)
	if height < 5.0 and _plane.position.y < 8.0:
		climb = -0.5
	var nose: float = clampf((climb - _plane.linear_velocity.y) * 3.0 + 4.0 + absf(bank) * 0.1, -8.0, 14.0)
	var turning: Vector3 = _plane.angular_velocity * _plane.global_basis
	_plane.pitch = (nose - _nose_angle()) * 0.08 - turning.x * 0.6
	_plane.roll = (bank - _bank_angle()) * 0.03 + turning.z * 0.3


## Which way the back edge of a part points, in the plane's own directions.
func _back_edge(model: Node3D, part: String) -> Vector3:
	var surface: Node3D = model.find_child(part)
	return _plane.global_basis.inverse() * surface.global_basis.z.normalized()


func _heading() -> Vector3:
	var forward: Vector3 = -_plane.global_basis.z
	return Vector3(forward.x, 0.0, forward.z).normalized()


## Degrees above the horizon.
func _nose_angle() -> float:
	return rad_to_deg(asin(clampf(-_plane.global_basis.z.y, -1.0, 1.0)))


## Degrees to the right.
func _bank_angle() -> float:
	return rad_to_deg(atan2(-_plane.global_basis.x.y, _plane.global_basis.y.y))
