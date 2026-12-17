extends GdUnitTestSuite
## Compares the trainer with published numbers of real four-seat planes with 160 hp and fixed gear.
##
## The reference is the 1978 handbook of the Cessna 172N: 125 kt at sea level, 770 ft/min, stall at 50 kt
## (44 with flaps), 805 ft of take-off roll. Ours has 3% more weight on 10% less wing, so it stalls a bit faster.
## If a change breaks one of these, the change is wrong. Don't move the limits to make it pass.

const KNOT: float = 0.514444
const FILE: String = "res://game/aircraft/trainer/aircraft.json"

var _model: FlightModel
var _lab: FlightLab


func before_test() -> void:
	_model = FlightModel.new(AircraftData.read(FILE))
	_model.fuel["left tank"] = 58.0
	_model.fuel["right tank"] = 58.0
	_model.loads["front passenger"] = 80.0
	_model.loads["back seat"] = 79.0
	_model.weigh()
	_lab = FlightLab.new(_model)


func test_the_air_is_the_standard_atmosphere() -> void:
	var air: Atmosphere = Atmosphere.new()
	assert_float(air.density(0.0)).is_equal_approx(1.225, 0.001)
	assert_float(air.density(3048.0)).is_equal_approx(0.9046, 0.002)
	assert_float(air.pressure(5500.0)).is_equal_approx(50507.0, 150.0)
	assert_float(air.temperature(2000.0)).is_equal_approx(275.15, 0.05)


func test_it_stalls_like_a_real_one() -> void:
	var clean: float = _lab.stall_speed(0.0) / KNOT
	var with_flaps: float = _lab.stall_speed(1.0) / KNOT
	assert_float(clean).is_between(47.0, 55.0)
	assert_float(with_flaps).is_between(41.0, 49.0)
	assert_float(with_flaps).is_less(clean - 3.0)


func test_it_climbs_like_a_real_one() -> void:
	var climb: Vector2 = _lab.best_climb()
	assert_float(climb.y / FlightLab.FEET_PER_MINUTE).is_between(690.0, 900.0)
	assert_float(climb.x / KNOT).is_between(66.0, 82.0)


func test_it_glides_like_a_real_one() -> void:
	var glide: Vector2 = _lab.best_glide()
	assert_float(glide.y).is_between(8.5, 12.0)
	assert_float(glide.x / KNOT).is_between(60.0, 76.0)


func test_it_goes_as_fast_as_a_real_one() -> void:
	assert_float(_lab.level_speed(1.0) / KNOT).is_between(119.0, 131.0)
	assert_float(_model.engine.rpm()).is_between(2600.0, 2800.0)


func test_height_takes_power_and_climb_away() -> void:
	_lab.balance(73.0 * KNOT, 1.0, 0.0)
	var low: float = sin(_lab.path)
	var low_power: float = _lab.power_part()
	_lab.height = 3000.0
	_lab.balance(85.0 * KNOT, 1.0, 0.0)
	assert_float(sin(_lab.path)).is_less(low * 0.6)
	assert_float(_lab.power_part()).is_less(low_power * 0.85)


func test_it_is_steady_in_every_direction() -> void:
	assert_float(_lab.steadiness(90.0 * KNOT)).is_between(0.08, 0.35)
	var sideways: Vector2 = _lab.sideways(90.0 * KNOT)
	assert_float(sideways.x).is_between(0.03, 0.12)
	assert_float(sideways.y).is_between(0.04, 0.13)
	assert_float(rad_to_deg(_lab.roll_rate(90.0 * KNOT))).is_between(40.0, 75.0)


func test_weight_at_the_back_makes_it_less_steady() -> void:
	var before: float = _lab.steadiness(90.0 * KNOT)
	_model.loads["cargo"] = 50.0
	_model.weigh()
	assert_float(_lab.steadiness(90.0 * KNOT)).is_less(before - 0.02)


func test_the_propeller_pulls_to_the_left() -> void:
	_lab.balance(60.0 * KNOT, 1.0, 0.0)
	_lab.settle(60.0 * KNOT, _lab.angle, _lab.stick)
	# Positive turns left around Y and rolls left around Z.
	assert_float(_model.torque.y).is_greater(50.0)
	assert_float(_model.torque.z).is_greater(50.0)


func test_the_ground_makes_flying_easier() -> void:
	_lab.settle(30.0, 0.12, 0.0)
	var high: Vector3 = _model.force
	for i: int in 45:
		_model.step(Vector3(0.0, -sin(0.12), -cos(0.12)) * 30.0, Vector3.ZERO, 0.0, 1.2, 1.0 / 120.0)
	var flow: Vector3 = Vector3(0.0, sin(0.12), cos(0.12))
	assert_float(_model.force.y).is_greater(high.y * 1.02)
	# Less of the lift turns into drag, which is why planes float before touching down.
	var up: Vector3 = Vector3(0.0, cos(0.12), -sin(0.12))
	var far_low: float = _model.force.dot(up) / _model.force.dot(flow)
	assert_float(far_low).is_greater(high.dot(up) / high.dot(flow) * 1.07)


func test_the_engine_burns_fuel_and_stops_without_it() -> void:
	_model.throttle = 1.0
	_lab.settle(55.0, 0.02, 0.0)
	# Full power takes between 30 and 55 litres an hour.
	assert_float(_model.engine.fuel_flow * 3600.0 / 0.72).is_between(30.0, 55.0)
	_model.fuel["left tank"] = 0.0
	_model.fuel["right tank"] = 0.0
	for i: int in 600:
		_model.step(Vector3(0.0, 0.0, -40.0), Vector3.ZERO, 500.0, 100.0, 1.0 / 120.0)
	assert_bool(_model.engine.is_running()).is_false()


func test_too_lean_or_too_rich_loses_power() -> void:
	var powers: Array[float] = []
	for mixture: float in [0.5, 0.85, 1.0]:
		_model.mixture = mixture
		_model.throttle = 1.0
		_lab.height = 3000.0
		_lab.settle(50.0, 0.03, 0.0)
		powers.append(_model.engine.power())
	assert_float(powers[1]).is_greater(powers[0])
	assert_float(powers[1]).is_greater(powers[2])


func test_a_wrong_file_says_what_is_wrong() -> void:
	var data: Dictionary = AircraftData.read(FILE)
	assert_array(AircraftData.problems(data)).is_empty()
	data.erase("engine")
	(data["surfaces"][0] as Dictionary)["airfoil"] = "nothing"
	assert_str(", ".join(AircraftData.problems(data))).contains("engine")
	data["engine"] = {"rated_rpm": 2700.0}
	assert_str(", ".join(AircraftData.problems(data))).contains("displacement_litres")
