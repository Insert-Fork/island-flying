class_name Wind
extends Node3D
## Steady wind with gusts. It's calmer near the ground and stronger around this node.
##
## The plane, the windsocks and the sea all ask here, so what you see is what pushes you.

## Where it blows to, in degrees: 0 is towards -Z (north) and 90 is towards +X (east).
@export var direction: float = 80.0
## Steady wind far from this node and close to it, in metres per second.
@export var far_speed: float = 4.0
@export var near_speed: float = 7.5
## Distance where it stops being stronger than far away, in metres.
@export var reach: float = 2600.0
## How much gusts add or take away: 0.5 is half of the steady wind.
@export_range(0.0, 1.0) var gusts: float = 0.45
## How much gusts change the direction, in degrees.
@export var swing: float = 22.0
## Seconds that a gust takes to come and go.
@export var gust_time: float = 5.0
## Part of the wind that's left at the ground.
@export_range(0.0, 1.0) var at_ground: float = 0.65
@export var sea: ShaderMaterial

var _time: float = 0.0
var _noise: FastNoiseLite = FastNoiseLite.new()


func _ready() -> void:
	add_to_group(&"wind")
	_noise.seed = 8
	_noise.frequency = 0.25
	_noise.fractal_octaves = 3


func _physics_process(delta: float) -> void:
	_time += delta


func _process(_delta: float) -> void:
	if sea == null:
		return
	# The sea follows the steady wind where the player is.
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		var now: Vector3 = steady_at(camera.global_position)
		sea.set_shader_parameter(&"wind", Vector2(now.x, now.z))


## The wind at a place, gusts included, in metres per second.
func at(place: Vector3) -> Vector3:
	var gust: float = _noise.get_noise_2d(_time / gust_time * 4.0, place.x * 0.002 + place.z * 0.003)
	var turn: float = _noise.get_noise_2d(_time / gust_time * 2.0 + 300.0, place.x * 0.002)
	var lift: float = _noise.get_noise_2d(_time / gust_time * 6.0 + 700.0, place.z * 0.002)
	var steady: Vector3 = steady_at(place)
	var strength: float = steady.length()
	var blown: Vector3 = steady.rotated(Vector3.UP, deg_to_rad(swing) * turn * 1.6) * (1.0 + gusts * gust * 2.0)
	# Bumps up and down, but not through the ground.
	blown.y = lift * gusts * strength * 0.5 * smoothstep(3.0, 40.0, place.y)
	return blown


## The wind at a place without gusts, in metres per second.
func steady_at(place: Vector3) -> Vector3:
	var away: float = Vector2(place.x - global_position.x, place.z - global_position.z).length()
	var strength: float = lerpf(near_speed, far_speed, smoothstep(reach * 0.35, reach, away))
	strength *= lerpf(at_ground, 1.0, smoothstep(0.0, 120.0, place.y))
	return Vector3.FORWARD.rotated(Vector3.UP, -deg_to_rad(direction)) * strength
