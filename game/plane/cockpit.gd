class_name Cockpit
extends Node3D
## The inside of the plane. Every dial shows what the plane is really doing.

## Degrees on the dial for each unit.
@export var degrees_per_kmh: float = 330.0 / 260.0
@export var degrees_per_rpm: float = 0.09
@export var degrees_per_climb: float = 15.0
## How fast needles move. Lower is lazier.
@export var needle_speed: float = 8.0
## How far the yoke turns and slides, in degrees and metres.
@export var yoke_turn: float = 65.0
@export var yoke_slide: float = 0.06

var _climb: float = 0.0
var _turning: float = 0.0
var _slip: float = 0.0

@onready var _plane: SmallPlane = get_parent()
@onready var _airspeed: Node3D = find_child("AirspeedNeedle")
@onready var _altitude: Node3D = find_child("AltitudeNeedle")
@onready var _altitude_slow: Node3D = find_child("AltitudeSlowNeedle")
@onready var _climb_needle: Node3D = find_child("ClimbNeedle")
@onready var _rpm: Node3D = find_child("RpmNeedle")
@onready var _hour: Node3D = find_child("HourNeedle")
@onready var _minute: Node3D = find_child("MinuteNeedle")
@onready var _turn_plane: Node3D = find_child("TurnPlane")
@onready var _slip_ball: Node3D = find_child("SlipBall")
@onready var _slip_place: Vector3 = _slip_ball.position
@onready var _heading: Node3D = find_child("HeadingCard")
@onready var _horizon: Node3D = find_child("HorizonBall")
@onready var _yokes: Array[Node3D] = [find_child("LeftYoke"), find_child("RightYoke")]
@onready var _yoke_z: float = _yokes[0].position.z
@onready var _throttle: Node3D = find_child("ThrottleKnob")
@onready var _throttle_z: float = _throttle.position.z


func _process(delta: float) -> void:
	if not visible:
		return
	var follow: float = 1.0 - exp(-needle_speed * delta)
	var slow: float = 1.0 - exp(-2.5 * delta)
	var directions: Basis = _plane.global_basis
	_set_needle(_airspeed, minf(_plane.speed() * 3.6, 262.0) * degrees_per_kmh, follow)
	var height: float = maxf(_plane.global_position.y, 0.0)
	_set_needle(_altitude, height * 0.36, follow)
	_set_needle(_altitude_slow, height * 0.036, follow)
	_climb = lerpf(_climb, clampf(_plane.linear_velocity.y, -11.0, 11.0), slow)
	_climb_needle.rotation.z = -deg_to_rad(-90.0 + _climb * degrees_per_climb)
	_set_needle(_rpm, -135.0 + rpm() * degrees_per_rpm, follow)

	var forward: Vector3 = -directions.z
	_heading.rotation.z = atan2(forward.x, -forward.z)
	_turning = lerpf(_turning, -_plane.angular_velocity.y, slow)
	_turn_plane.rotation.z = -clampf(rad_to_deg(_turning) * 3.3, -45.0, 45.0) * PI / 180.0
	_slip = lerpf(_slip, clampf(_plane.side_load * 0.06, -0.02, 0.02), slow)
	_slip_ball.position.x = _slip_place.x - _slip
	# The ball stays level with the world while the plane turns around it.
	var nose: float = asin(clampf(forward.y, -1.0, 1.0))
	var bank: float = atan2(-directions.x.y, directions.y.y)
	_horizon.basis = Basis(Vector3.BACK, bank) * Basis(Vector3.RIGHT, nose)

	var day: Day = get_tree().get_first_node_in_group(&"day") as Day
	if day != null:
		_minute.rotation.z = -TAU * fposmod(day.hour, 1.0)
		_hour.rotation.z = -TAU * fposmod(day.hour, 12.0) / 12.0
	for yoke: Node3D in _yokes:
		yoke.rotation.z = -deg_to_rad(yoke_turn) * _plane.roll
		yoke.position.z = _yoke_z + yoke_slide * _plane.pitch
	_throttle.position.z = _throttle_z + 0.05 * (0.5 - _plane.throttle)


## Turns of the engine per minute.
func rpm() -> float:
	if _plane.is_broken:
		return 0.0
	return lerpf(700.0, 2450.0, _plane.throttle) + 4.5 * _plane.speed()


func _set_needle(needle: Node3D, degrees: float, follow: float) -> void:
	needle.rotation.z = lerp_angle(needle.rotation.z, -deg_to_rad(degrees), follow)
