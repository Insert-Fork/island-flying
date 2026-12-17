extends GdUnitTestSuite
## Compares the gusts with the Dryden model and with published tables, without opening the game.

const FOOT: float = 0.3048


func test_the_strength_near_the_ground_is_the_published_one() -> void:
	var air: Turbulence = Turbulence.new(1)
	# MIL-F-8785C: a tenth of the wind up and down, and more sideways close to the ground.
	var low: Vector2 = air.strength_at(100.0 * FOOT, 30.0, 10.0)
	assert_float(low.y).is_equal_approx(1.0, 0.001)
	assert_float(low.x).is_equal_approx(1.0 / pow(0.2593, 0.4), 0.001)
	# At 1000 feet both are the same.
	var high: Vector2 = air.strength_at(1000.0 * FOOT, 305.0, 10.0)
	assert_float(high.x).is_equal_approx(high.y, 0.001)
	assert_float(air.size_at(1000.0 * FOOT).x).is_equal_approx(1000.0 * FOOT, 0.1)
	assert_float(air.size_at(200.0 * FOOT).y).is_equal_approx(200.0 * FOOT, 0.01)


func test_the_strength_high_up_is_the_published_one() -> void:
	# NASA TM-4168.
	var moderate: Turbulence = Turbulence.new(1, Turbulence.Severity.MODERATE)
	var severe: Turbulence = Turbulence.new(1, Turbulence.Severity.SEVERE)
	var average: Turbulence = Turbulence.new(1, Turbulence.Severity.AVERAGE)
	assert_vector(moderate.strength_at(2000.0, 2000.0, 0.0)).is_equal_approx(Vector2(1.65, 1.43), Vector2.ONE * 0.001)
	assert_vector(severe.strength_at(4000.0, 4000.0, 0.0)).is_equal_approx(Vector2(6.24, 5.13), Vector2.ONE * 0.001)
	assert_vector(moderate.strength_at(3000.0, 3000.0, 0.0)).is_equal_approx(Vector2(1.845, 1.555), Vector2.ONE * 0.001)
	assert_float(average.strength_at(2000.0, 2000.0, 0.0).x).is_equal_approx(1.65 * 0.0979 + 4.35 * 0.0111, 0.001)
	assert_float(severe.size_at(2000.0).x).is_equal_approx(533.4, 0.1)
	assert_vector(Turbulence.new(1, Turbulence.Severity.NONE).strength_at(10.0, 10.0, 20.0)).is_equal(Vector2.ZERO)


func test_the_gusts_are_as_strong_as_they_say() -> void:
	# Near the ground at the game's step, and high up with long steps: the filters don't depend on the step.
	for case: Array in [[60.0, 35.0, 1.0 / 120.0, 400000], [2500.0, 50.0, 0.2, 200000]]:
		var air: Turbulence = Turbulence.new(5, Turbulence.Severity.MODERATE, 10.7)
		var strength: Vector2 = air.strength_at(case[0], case[0], 8.0)
		var squares: Vector3 = Vector3.ZERO
		var rolls: float = 0.0
		for i: int in case[3]:
			air.step(case[1], case[0], case[0], 8.0, case[2])
			squares += air.gust * air.gust
			rolls += air.turning.z * air.turning.z
		squares /= case[3]
		assert_float(sqrt(squares.x)).is_equal_approx(strength.x, strength.x * 0.1)
		assert_float(sqrt(squares.y)).is_equal_approx(strength.y, strength.y * 0.1)
		assert_float(sqrt(squares.z)).is_equal_approx(strength.x, strength.x * 0.1)
		var roll: float = air.roll_strength(strength.y, air.size_at(case[0]).y)
		assert_float(sqrt(rolls / case[3])).is_equal_approx(roll, roll * 0.1)


func test_the_gusts_are_as_big_as_they_say() -> void:
	# How much a gust looks like itself after flying its own size: e^-1 ahead, and half of that to the side.
	var air: Turbulence = Turbulence.new(3, Turbulence.Severity.MODERATE)
	var size: float = air.size_at(2500.0).x
	var past: Array[Vector3] = []
	for i: int in 200000:
		air.step(50.0, 2500.0, 2500.0, 0.0, size / 50.0 / 10.0)
		past.append(air.gust)
	var same: Vector3 = Vector3.ZERO
	var later: Vector3 = Vector3.ZERO
	for i: int in past.size() - 10:
		same += past[i] * past[i]
		later += past[i] * past[i + 10]
	assert_float(later.z / same.z).is_equal_approx(exp(-1.0), 0.04)
	assert_float(later.x / same.x).is_equal_approx(exp(-1.0) * 0.5, 0.04)
	assert_float(later.y / same.y).is_equal_approx(exp(-1.0) * 0.5, 0.04)


func test_air_that_rolls_lifts_one_wing() -> void:
	var model: FlightModel = FlightModel.new(AircraftData.read("res://game/aircraft/trainer/aircraft.json"))
	var rolls: Array[float] = []
	for air_turning: Vector3 in [Vector3.ZERO, Vector3(0.0, 0.0, 0.2)]:
		model.reset()
		for i: int in 45:
			model.step(Vector3(0.0, -2.0, -45.0), Vector3.ZERO, 500.0, 500.0, 1.0 / 120.0, air_turning)
		rolls.append(model.torque.z)
	# The air goes up under the right wing, so the plane rolls left, which is positive around Z.
	assert_float(rolls[1]).is_greater(rolls[0] + 500.0)
