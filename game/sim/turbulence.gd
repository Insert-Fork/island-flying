class_name Turbulence
## Gusts that follow the Dryden model, for something that moves through the air.
##
## The air is a frozen pattern that you fly through: the faster you go, the quicker the bumps come. White
## noise goes through filters with the shape and the strength that were measured in real flights. Besides
## pushing, the air turns, so a gust can lift one wing and drop the other.
##
## Sources:
## - Filters, sizes and strength below 1000 feet: MIL-F-8785C, 3.7, as given in
##   https://www.mathworks.com/help/aeroblks/drydenwindturbulencemodeldiscrete.html and
##   https://arxiv.org/pdf/2403.12378
## - Strength above 2000 feet: NASA TM-4168 (Justus, 1990), the tables in its listing and its equation 9.
##   https://ntrs.nasa.gov/citations/19900007073

## AVERAGE is the mean of every day, calm ones included. MODERATE and SEVERE are inside that kind of air.
enum Severity { NONE, AVERAGE, MODERATE, SEVERE }

const FOOT: float = 0.3048
## Under this the formulas for the ground apply, and over HIGH the tables do. In between it's a straight line.
const LOW: float = 1000.0 * FOOT
const HIGH: float = 2000.0 * FOOT
## The formulas divide by the height, so they stop here: 10 feet.
const LOWEST: float = 10.0 * FOOT
## Height where the wind near the ground is measured: 20 feet.
const WIND_HEIGHT: float = 20.0 * FOOT
## Size of the gusts above 2000 feet: 1750 feet.
const HIGH_SIZE: float = 1750.0 * FOOT

## Height above the sea in metres. Then, for moderate and for severe turbulence, the strength of the gusts
## sideways and up in m/s. Last, how often you find each one, from 0 to 1.
const STRENGTHS: Array[Array] = [
	[0.0, 1.25, 0.98, 3.06, 2.41, 0.867, 0.010],
	[1000.0, 1.65, 1.36, 3.90, 3.21, 0.199, 0.025],
	[2000.0, 1.65, 1.43, 4.35, 3.78, 0.0979, 0.0111],
	[4000.0, 2.04, 1.68, 6.24, 5.13, 0.0738, 0.0063],
	[6000.0, 2.13, 1.69, 7.16, 5.69, 0.0650, 0.0056],
	[8000.0, 2.15, 1.69, 7.59, 5.98, 0.0704, 0.0049],
	[10000.0, 2.23, 1.73, 7.72, 6.00, 0.0677, 0.0043],
]

var severity: Severity = Severity.AVERAGE
## How wide the plane is, in metres. Gusts smaller than this don't turn it.
var span: float = 10.0

## How the air moves now in m/s, and how it turns in rad/s: X right, Y up and -Z the way you go, always level.
var gust: Vector3 = Vector3.ZERO
var turning: Vector3 = Vector3.ZERO

var _random: RandomNumberGenerator = RandomNumberGenerator.new()
# The filters keep these with a strength of 1, so the strength can change with the height.
var _ahead: float = 0.0
var _aside: Vector2 = Vector2.ZERO
var _up: Vector2 = Vector2.ZERO
var _roll: float = 0.0
## The gusts as the whole plane feels them, which is later than its middle does.
var _slow_up: float = 0.0
var _slow_aside: float = 0.0


func _init(number: int, how_bad: Severity = Severity.AVERAGE, wide: float = 10.0) -> void:
	_random.seed = number
	severity = how_bad
	span = wide


## One step. `speed` is through the air, `above_ground` and `height` (above the sea) are in metres, and
## `ground_wind` is the steady wind at WIND_HEIGHT. Everything in metres and seconds.
func step(speed: float, above_ground: float, height: float, ground_wind: float, delta: float) -> void:
	var fast: float = maxf(speed, 1.0)
	var strength: Vector2 = strength_at(above_ground, height, ground_wind)
	var size: Vector2 = size_at(above_ground)

	_ahead = _filter(_ahead, fast * delta / size.x)
	_aside = _filter_twice(_aside, fast * delta / size.x)
	_up = _filter_twice(_up, fast * delta / size.y)
	gust = Vector3(_shape(_aside) * strength.x, _shape(_up) * strength.y, _ahead * strength.x)

	# The wings average the gusts that are smaller than them: 4b / (pi V) for pitch and roll, 3b / (pi V) for yaw.
	var pitch_size: float = 4.0 * span / PI
	var yaw_size: float = 3.0 * span / PI
	_slow_up = lerpf(gust.y, _slow_up, exp(-fast * delta / pitch_size))
	_slow_aside = lerpf(gust.x, _slow_aside, exp(-fast * delta / yaw_size))
	_roll = _filter(_roll, fast * delta / pitch_size)
	turning = Vector3((gust.y - _slow_up) / pitch_size, -(gust.x - _slow_aside) / yaw_size,
		_roll * roll_strength(strength.y, size.y))


## Typical gusts in m/s: x sideways and ahead, y up and down.
func strength_at(above_ground: float, height: float, ground_wind: float) -> Vector2:
	if severity == Severity.NONE:
		return Vector2.ZERO
	var low: float = clampf(above_ground, LOWEST, LOW)
	var near_ground: Vector2 = Vector2(1.0 / pow(0.177 + 0.000823 * low / FOOT, 0.4), 1.0) * 0.1 * ground_wind
	if above_ground <= LOW:
		return near_ground
	return near_ground.lerp(_strength_high_up(height), clampf((above_ground - LOW) / (HIGH - LOW), 0.0, 1.0))


## Size of the gusts in metres: x sideways and ahead, y up and down.
func size_at(above_ground: float) -> Vector2:
	var low: float = clampf(above_ground, LOWEST, LOW)
	var near_ground: Vector2 = Vector2(low / pow(0.177 + 0.000823 * low / FOOT, 1.2), low)
	return near_ground.lerp(Vector2.ONE * HIGH_SIZE, clampf((above_ground - LOW) / (HIGH - LOW), 0.0, 1.0))


## How fast the air rolls, in rad/s. It's the area under the roll spectrum of MIL-F-8785C.
func roll_strength(up_strength: float, up_size: float) -> float:
	return up_strength * PI * sqrt(0.8 * pow(PI * up_size / (4.0 * span), 1.0 / 3.0) / (8.0 * span * up_size))


func _strength_high_up(height: float) -> Vector2:
	for i: int in STRENGTHS.size() - 1:
		if height < STRENGTHS[i + 1][0]:
			var part: float = clampf(inverse_lerp(STRENGTHS[i][0], STRENGTHS[i + 1][0], height), 0.0, 1.0)
			return _row(STRENGTHS[i]).lerp(_row(STRENGTHS[i + 1]), part)
	return _row(STRENGTHS[-1])


func _row(row: Array) -> Vector2:
	var moderate: Vector2 = Vector2(row[1], row[2])
	var severe: Vector2 = Vector2(row[3], row[4])
	match severity:
		Severity.MODERATE:
			return moderate
		Severity.SEVERE:
			return severe
	return moderate * row[5] + severe * row[6]


## 1 / (1 + T s), solved exactly for any step. `part` is the step divided by T.
func _filter(now: float, part: float) -> float:
	var kept: float = exp(-part)
	return now * kept + sqrt(1.0 - kept * kept) * _random.randfn()


## The same filter once (x) and twice (y), with the same noise.
func _filter_twice(now: Vector2, part: float) -> Vector2:
	var kept: float = exp(-part)
	var once: float = 1.0 - kept * kept
	var both: float = 0.5 - kept * kept * (part + 0.5)
	var twice: float = 0.5 - kept * kept * (part * part + part + 0.5)
	var noise: float = _random.randfn()
	var share: float = both / sqrt(once) if once > 0.0 else 0.0
	return Vector2(now.x * kept + sqrt(once) * noise,
		kept * (now.y + part * now.x) + share * noise + sqrt(maxf(twice - share * share, 0.0)) * _random.randfn())


## (1 + sqrt(3) T s) / (1 + T s)^2, from the two filters and with a strength of 1.
func _shape(filters: Vector2) -> float:
	return (sqrt(3.0) * filters.x + (1.0 - sqrt(3.0)) * filters.y) / sqrt(2.0)
