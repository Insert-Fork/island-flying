extends Building
## Shows where the wind blows and how hard: it hangs down when it's calm and stands out when it's strong.

## Wind that fills the sock completely, in metres per second.
@export var full_at: float = 8.0

var _sock: MeshInstance3D
var _gusts: Turbulence
var _wind: Wind
var _lean: float = 1.2
var _turn: float = 0.0


func _ready() -> void:
	super()
	_sock = Props.make("Windsock")
	_sock.position.y = 5.8
	add_child(_sock)
	_find_wind.call_deferred()


func _find_wind() -> void:
	_wind = get_tree().get_first_node_in_group(&"wind") as Wind
	if _wind != null:
		_gusts = _wind.gusts_for(hash(String(get_path())), 1.0)


func _process(delta: float) -> void:
	if _wind == null:
		return
	var blown: Vector3 = _wind.steady_at(_sock.global_position)
	if blown.length() > 0.1:
		# The wind carries the gusts past the sock, which is as high above the ground as its pole.
		var ground: float = _sock.global_position.y - _sock.position.y
		_gusts.step(blown.length(), _sock.position.y, _sock.global_position.y,
			_wind.ground_wind(_sock.global_position, ground), delta)
		blown += Basis.looking_at(blown, Vector3.UP) * _gusts.gust
	var strength: float = blown.length()
	var flutter: float = 0.05 * sin(Time.get_ticks_msec() * 0.011) * minf(strength * 0.3, 1.0)
	_lean = lerpf(_lean, lerpf(1.35, 0.05, clampf(strength / full_at, 0.0, 1.0)), 1.0 - exp(-3.0 * delta))
	_turn = lerp_angle(_turn, atan2(blown.x, blown.z), 1.0 - exp(-2.5 * delta))
	_sock.global_rotation = Vector3(_lean + flutter, _turn + flutter, 0.0)
