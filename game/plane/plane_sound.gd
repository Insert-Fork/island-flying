class_name PlaneSound
extends Node
## Tells you the power, the speed and how close the stall is without looking.

## Pitch of the engine when idling and at full power. 1 is a fast cruise.
@export var idle_pitch: float = 0.36
@export var full_pitch: float = 1.08
## Flying fast makes the propeller spin a bit faster too.
@export var pitch_from_speed: float = 0.12
## Speed where the air is loudest, in metres per second.
@export var loud_air_speed: float = 65.0
## How close to the stall the shaking and the horn start. 1 is the stall itself.
@export var buffet_from: float = 0.72
@export var horn_from: float = 0.86
@export var engine_volume: float = 0.55

var _power: float = 0.0

@onready var _plane: SmallPlane = get_parent()
@onready var _engine: AudioStreamPlayer = _add(Sounds.loop("engine"))
@onready var _propeller: AudioStreamPlayer = _add(Sounds.loop("propeller"))
@onready var _air: AudioStreamPlayer = _add(Sounds.loop("air"))
@onready var _buffet: AudioStreamPlayer = _add(Sounds.loop("buffet"))
@onready var _horn: AudioStreamPlayer = _add(Sounds.loop("stall_horn"))
@onready var _rolling: AudioStreamPlayer = _add(Sounds.loop("rolling"))
@onready var _touch: AudioStreamPlayer = _add(Sounds.once("touch"))
@onready var _crash: AudioStreamPlayer = _add(Sounds.once("crash", 0.9))
@onready var _splash: AudioStreamPlayer = _add(Sounds.once("splash", 0.9))


func _ready() -> void:
	for player: AudioStreamPlayer in [_engine, _propeller, _air, _buffet, _horn, _rolling]:
		player.play()
	_plane.touched_down.connect(_on_touched_down)
	_plane.broke.connect(_on_broke)


func _process(delta: float) -> void:
	var speed: float = _plane.speed()
	var fast: float = clampf(speed / loud_air_speed, 0.0, 1.2)
	var wanted: float = 0.0 if _plane.is_broken else 0.15 + 0.85 * _plane.throttle
	_power = lerpf(_power, wanted, 1.0 - exp(-3.5 * delta))
	var spin: float = lerpf(idle_pitch, full_pitch, clampf((_power - 0.15) / 0.85, 0.0, 1.0)) + pitch_from_speed * fast
	_engine.pitch_scale = maxf(spin, 0.1)
	_propeller.pitch_scale = maxf(spin, 0.1)
	_engine.volume_linear = engine_volume * smoothstep(0.0, 0.15, _power) * (0.45 + 0.55 * _power)
	_propeller.volume_linear = 0.35 * _power * _power
	_air.volume_linear = 0.75 * fast * fast
	_air.pitch_scale = 0.75 + 0.55 * fast

	var close: float = 0.0 if _plane.is_on_ground() or _plane.is_broken else _plane.stall_closeness()
	_buffet.volume_linear = 0.8 * smoothstep(buffet_from, 1.1, close)
	_horn.volume_linear = move_toward(_horn.volume_linear, 0.30 if close > horn_from else 0.0, delta * 4.0)
	var rolling: float = clampf(_plane.linear_velocity.length() / 25.0, 0.0, 1.0) if _plane.is_on_ground() else 0.0
	_rolling.volume_linear = 0.55 * rolling
	_rolling.pitch_scale = 0.6 + 0.6 * rolling


## True when you can hear that a stall is coming.
func is_warning() -> bool:
	return _horn.volume_linear > 0.05


func _add(player: AudioStreamPlayer) -> AudioStreamPlayer:
	add_child(player)
	return player


func _on_touched_down(sink: float) -> void:
	_touch.volume_linear = clampf(0.3 + sink * 0.2, 0.0, 1.0)
	_touch.pitch_scale = randf_range(0.92, 1.08)
	_touch.play()


func _on_broke(_reason: String) -> void:
	if _plane.is_in_the_sea:
		_splash.play()
	else:
		_crash.play()
