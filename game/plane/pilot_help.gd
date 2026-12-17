class_name PilotHelp
## Does with the stick what a pilot's hand does without thinking, for people who fly with keys.
##
## It never changes the physics: it only moves the same controls as the player. P turns it off.

## How hard it holds the wings and the nose where you left them.
var hold: float = 1.6
## How hard it stops the plane from turning on its own.
var calm: float = 0.55
var is_on: bool = true

var _bank: float = 0.0
var _nose: float = 0.0
var _heading: float = 0.0
var _was_rolling: bool = true
var _was_pitching: bool = true


## Forgets where the wings and the nose were, because the plane is somewhere else now.
func forget() -> void:
	_was_rolling = true
	_was_pitching = true


## The stick and the pedals after helping: x is roll, y is pitch and z is yaw. `asked` is what the player does.
func help(plane: SmallPlane, asked: Vector3) -> Vector3:
	if not is_on or plane.is_broken:
		return asked
	var directions: Basis = plane.global_basis
	var forward: Vector3 = -directions.z
	var bank: float = atan2(-directions.x.y, directions.y.y)
	var nose: float = asin(clampf(forward.y, -1.0, 1.0))
	var turning: Vector3 = plane.angular_velocity * directions
	var helped: Vector3 = asked
	if plane.is_on_ground():
		# Keeps rolling straight while you don't touch the pedals.
		var heading: float = atan2(forward.x, -forward.z)
		if absf(asked.z) > 0.02 or plane.linear_velocity.length() < 2.0:
			_heading = heading
		else:
			helped.z = clampf(wrapf(_heading - heading, -PI, PI) * 5.0 + turning.y * 1.5, -1.0, 1.0)
		_was_rolling = true
		_was_pitching = true
		return helped

	var strength: float = minf(1.0, pow(70.0 / maxf(plane.indicated_knots(), 30.0), 2.0))
	if absf(asked.x) > 0.02:
		_was_rolling = true
	else:
		if _was_rolling:
			_was_rolling = false
			# Almost level becomes level.
			_bank = 0.0 if absf(bank) < 0.07 else clampf(bank, -1.05, 1.05)
		helped.x = clampf((_bank - bank) * hold + turning.z * calm, -1.0, 1.0) * strength
	if absf(asked.y) > 0.02:
		_was_pitching = true
	else:
		if _was_pitching:
			_was_pitching = false
			_nose = nose
		helped.y = clampf((_nose - nose) * hold * 1.5 - turning.x * calm, -0.6, 0.6) * strength
	if absf(asked.z) < 0.02:
		# Feet on the pedals: keep the air coming straight from the front.
		var air: Vector3 = plane.air_velocity() * directions
		helped.z = clampf(atan2(air.x, -air.z) * 2.5, -0.7, 0.7)
	return helped
