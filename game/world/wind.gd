class_name Wind
extends Node3D
## The steady wind. It's calmer near the ground and stronger around this node.
##
## The plane, the windsocks and the sea all ask here, so what you see is what pushes you. Whatever moves in it
## gets its own gusts from `gusts_for`.

## Where it blows to, in degrees: 0 is towards -Z (north) and 90 is towards +X (east).
@export var direction: float = 80.0
## Steady wind far from this node and close to it, in metres per second.
@export var far_speed: float = 4.0
@export var near_speed: float = 7.5
## Distance where it stops being stronger than far away, in metres.
@export var reach: float = 2600.0
## How rough the air is above 300 metres. Closer to the ground it depends on the wind.
@export var severity: Turbulence.Severity = Turbulence.Severity.AVERAGE
## Part of the wind that's left at the ground.
@export_range(0.0, 1.0) var at_ground: float = 0.65
@export var sea: ShaderMaterial


func _ready() -> void:
	add_to_group(&"wind")


func _process(_delta: float) -> void:
	if sea == null:
		return
	# The sea follows the steady wind where the player is.
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		var now: Vector3 = steady_at(camera.global_position)
		sea.set_shader_parameter(&"wind", Vector2(now.x, now.z))


## Gusts for something this wide, in metres. The same number always gives the same gusts.
func gusts_for(number: int, wide: float) -> Turbulence:
	return Turbulence.new(number, severity, wide)


## How hard it blows near the ground under a place, which decides how rough the air is there.
func ground_wind(place: Vector3, ground: float) -> float:
	return steady_at(Vector3(place.x, ground + Turbulence.WIND_HEIGHT, place.z)).length()


## The wind at a place without gusts, in metres per second.
func steady_at(place: Vector3) -> Vector3:
	var away: float = Vector2(place.x - global_position.x, place.z - global_position.z).length()
	var strength: float = lerpf(near_speed, far_speed, smoothstep(reach * 0.35, reach, away))
	strength *= lerpf(at_ground, 1.0, smoothstep(0.0, 120.0, place.y))
	return Vector3.FORWARD.rotated(Vector3.UP, -deg_to_rad(direction)) * strength
