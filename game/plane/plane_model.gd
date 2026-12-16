class_name PlaneModel
extends Node3D
## Makes the model match what the plane is doing: control surfaces, flaps, nose wheel and propeller.

## How far each surface turns with the stick all the way, in degrees.
@export var aileron_angle: float = 18.0
@export var elevator_angle: float = 22.0
@export var rudder_angle: float = 24.0
@export var flap_angle: float = 34.0
## Propeller speed with the engine idling and at full power, in turns per second.
@export var idle_speed: float = 2.0
@export var full_speed: float = 38.0
## Above this speed you see a blur instead of the blades, in turns per second.
@export var blur_speed: float = 8.0
## How quickly the propeller changes speed. Lower feels heavier.
@export var engine_response: float = 2.5

var _propeller_speed: float = 0.0

@onready var _plane: SmallPlane = get_parent()
@onready var _nose_wheel: LandingWheel = _plane.get_node("NoseWheel")
@onready var _left_aileron: Node3D = find_child("LeftAileron")
@onready var _right_aileron: Node3D = find_child("RightAileron")
@onready var _left_flap: Node3D = find_child("LeftFlap")
@onready var _right_flap: Node3D = find_child("RightFlap")
@onready var _elevator: Node3D = find_child("Elevator")
@onready var _rudder: Node3D = find_child("Rudder")
@onready var _nose_gear: Node3D = find_child("NoseGear")
@onready var _propeller: Node3D = find_child("PropellerModel")
@onready var _blades: Node3D = find_child("Blades")
@onready var _blur: Node3D = find_child("PropellerBlur")

# Where each part sits with the stick in the middle. The hinges aren't straight.
@onready var _left_aileron_rest: Basis = _left_aileron.basis
@onready var _right_aileron_rest: Basis = _right_aileron.basis
@onready var _left_flap_rest: Basis = _left_flap.basis
@onready var _right_flap_rest: Basis = _right_flap.basis
@onready var _rudder_rest: Basis = _rudder.basis


func _process(delta: float) -> void:
	var aileron: float = deg_to_rad(aileron_angle) * _plane.roll
	_left_aileron.basis = _left_aileron_rest * Basis(Vector3.RIGHT, aileron)
	_right_aileron.basis = _right_aileron_rest * Basis(Vector3.RIGHT, -aileron)
	var flap: Basis = Basis(Vector3.RIGHT, deg_to_rad(flap_angle) * _plane.flaps_now)
	_left_flap.basis = _left_flap_rest * flap
	_right_flap.basis = _right_flap_rest * flap
	_elevator.rotation.x = deg_to_rad(elevator_angle) * -_plane.pitch
	_rudder.basis = _rudder_rest * Basis(Vector3.UP, deg_to_rad(rudder_angle) * _plane.yaw)
	_nose_gear.rotation.y = _nose_wheel.rotation.y

	var wanted: float = 0.0 if _plane.is_broken else lerpf(idle_speed, full_speed, _plane.throttle)
	_propeller_speed = lerpf(_propeller_speed, wanted, 1.0 - exp(-engine_response * delta))
	_propeller.rotate_object_local(Vector3.FORWARD, TAU * _propeller_speed * delta)
	_blades.visible = _propeller_speed < blur_speed
	_blur.visible = not _blades.visible
