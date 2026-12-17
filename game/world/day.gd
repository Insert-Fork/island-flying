class_name Day
extends Node3D
## The sun, the sky and the light at every hour. T goes forward to the next part of the day.

## What time it is, from 0 to 24.
@export_range(0.0, 24.0) var hour: float = 9.5
## Hours that pass in each minute of play.
@export var hours_per_minute: float = 0.3
## T goes forward to the next of these.
@export var stops: PackedFloat32Array = [6.9, 12.0, 19.3, 22.5]
## Hours per second while going forward.
@export var hurry: float = 2.2
@export var sunrise: float = 6.3
@export var sunset: float = 20.0
## The highest the sun gets, in degrees.
@export var highest_sun: float = 62.0

@export_group("Materials")
@export var sky: ShaderMaterial
@export var clouds: ShaderMaterial
@export var runway_lights: StandardMaterial3D

## 0 in daylight, 1 at night.
var darkness: float = 0.0

# Everything below goes with the height of the sun, in degrees.
const HEIGHTS: Array[float] = [-12.0, -4.0, 2.0, 12.0, 35.0]
const TOPS: Array[Color] = [Color("0a1228"), Color("1f2c5a"), Color("3b5d98"), Color("2f6db8"), Color("2a6cc4")]
const HORIZONS: Array[Color] = [Color("1a2744"), Color("8a5a5c"), Color("f2ab74"), Color("e2dcd2"), Color("bfdaee")]
const LIGHTS: Array[Color] = [Color("8fa8e0"), Color("ff7a45"), Color("ff9d5c"), Color("ffe2b8"), Color("fff4e2")]
const ENERGIES: Array[float] = [0.30, 0.0, 0.75, 1.15, 1.3]
const AMBIENTS: Array[Color] = [Color("2a3a63"), Color("7d7190"), Color("b7a6b4"), Color("b9c9dc"), Color("bcd0e6")]
const AMBIENT_ENERGIES: Array[float] = [0.75, 0.6, 0.65, 0.75, 0.8]

var _goal: float = -1.0
var _wait: float = 0.0

@onready var _sun: DirectionalLight3D = $Sun
@onready var _air: Environment = ($Air as WorldEnvironment).environment


func _ready() -> void:
	add_to_group(&"day")
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_T:
		go_forward()


func _process(delta: float) -> void:
	if _goal >= 0.0:
		hour += hurry * delta
		if hour >= _goal:
			hour = fposmod(_goal, 24.0)
			_goal = -1.0
	else:
		hour = fposmod(hour + hours_per_minute * delta / 60.0, 24.0)
	_wait -= delta
	if _wait <= 0.0 or _goal >= 0.0:
		_wait = 0.25
		_apply()


## Goes on to the next part of the day.
func go_forward() -> void:
	var now: float = _goal if _goal >= 0.0 else hour
	hour = minf(hour, now)
	for stop: float in stops:
		if stop > fposmod(now, 24.0) + 0.3:
			_goal = stop + 24.0 * floorf(now / 24.0)
			return
	_goal = stops[0] + 24.0 * (floorf(now / 24.0) + 1.0)


## How high the sun is, in degrees. Below 0 it's under the horizon.
func sun_height() -> float:
	var clock: float = fposmod(hour, 24.0)
	var part: float = (clock - sunrise) / (sunset - sunrise)
	if part >= 0.0 and part <= 1.0:
		return sin(part * PI) * highest_sun
	var after: float = clock - sunset if clock > sunset else sunrise - clock
	return maxf(-after * 11.0, -30.0)


func _apply() -> void:
	var height: float = sun_height()
	darkness = 1.0 - smoothstep(-5.0, 4.0, height)
	var part: float = clampf((fposmod(hour, 24.0) - sunrise) / (sunset - sunrise), 0.0, 1.0)
	# It comes up in the east, goes over the south and sets in the west.
	var around: float = lerpf(-90.0, 90.0, part)
	var to_sun: Vector3 = Vector3.BACK.rotated(Vector3.RIGHT, -deg_to_rad(height)).rotated(Vector3.UP, -deg_to_rad(around))
	var is_moon: bool = height < -4.0
	var from: Vector3 = Vector3(-0.4, 0.75, 0.5).normalized() if is_moon else to_sun
	if from.y < 0.02:
		from.y = 0.02
		from = from.normalized()
	_sun.look_at_from_position(Vector3.ZERO, -from, Vector3.UP if from.y < 0.99 else Vector3.RIGHT)
	_sun.light_energy = _number(ENERGIES, height)
	_sun.light_color = _color(LIGHTS, height)
	_sun.shadow_enabled = _sun.light_energy > 0.02
	var top: Color = _color(TOPS, height)
	var horizon: Color = _color(HORIZONS, height)
	sky.set_shader_parameter(&"top", top)
	sky.set_shader_parameter(&"horizon", horizon)
	sky.set_shader_parameter(&"glow", _color(LIGHTS, height) if not is_moon else Color(0.75, 0.8, 0.95) * 0.7)
	sky.set_shader_parameter(&"sun_direction", from)
	sky.set_shader_parameter(&"night", darkness)
	_air.ambient_light_color = _color(AMBIENTS, height)
	_air.ambient_light_energy = _number(AMBIENT_ENERGIES, height)
	_air.fog_light_color = horizon
	var bright: float = lerpf(1.0, 0.12, darkness)
	clouds.set_shader_parameter(&"light", (_color(LIGHTS, height).lerp(Color.WHITE, 0.5) * bright).clamp())
	clouds.set_shader_parameter(&"shade", (horizon.lerp(top, 0.35).lerp(Color.WHITE, 0.25 * bright)).clamp())
	clouds.set_shader_parameter(&"sun_direction", from)
	runway_lights.emission_energy_multiplier = lerpf(0.3, 5.0, darkness)
	Props.light_windows(darkness)
	get_tree().set_group(&"night_lights", &"darkness", darkness)


func _between(height: float) -> Vector2:
	for i: int in HEIGHTS.size() - 1:
		if height < HEIGHTS[i + 1]:
			return Vector2(i, clampf((height - HEIGHTS[i]) / (HEIGHTS[i + 1] - HEIGHTS[i]), 0.0, 1.0))
	return Vector2(HEIGHTS.size() - 2, 1.0)


func _color(colors: Array[Color], height: float) -> Color:
	var place: Vector2 = _between(height)
	return colors[int(place.x)].lerp(colors[int(place.x) + 1], place.y)


func _number(numbers: Array[float], height: float) -> float:
	var place: Vector2 = _between(height)
	return lerpf(numbers[int(place.x)], numbers[int(place.x) + 1], place.y)
