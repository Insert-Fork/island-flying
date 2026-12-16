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

## True when you look from the inside: the body goes away and the cockpit takes its place.
var seen_from_inside: bool = false:
	set(value):
		seen_from_inside = value
		# The camera doesn't draw layer 20. The wings and wheels hang from the body, so it can't be hidden.
		_body.layers = 1 << 19 if value else 1
		_body.cast_shadow = (GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if value
			else GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		_antennas.visible = not value
## 0 in daylight, 1 at night. It turns on the landing light.
var darkness: float = 0.0:
	set(value):
		darkness = value
		_landing_light.visible = value > 0.05
		_landing_light.light_energy = 14.0 * value

var _propeller_speed: float = 0.0
var _landing_light: SpotLight3D

@onready var _plane: SmallPlane = get_parent()
@onready var _body: MeshInstance3D = find_child("Body")
@onready var _antennas: Node3D = find_child("Antennas")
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


func _ready() -> void:
	add_to_group(&"night_lights")
	_landing_light = SpotLight3D.new()
	_landing_light.position = Vector3(-2.0, 0.9, -0.4)
	_landing_light.rotation = Vector3(deg_to_rad(-5.0), 0.0, 0.0)
	_landing_light.spot_range = 260.0
	_landing_light.spot_angle = 16.0
	_landing_light.spot_attenuation = 0.8
	_landing_light.light_color = Color(1.0, 0.95, 0.85)
	_landing_light.visible = false
	add_child(_landing_light)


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
