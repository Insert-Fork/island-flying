extends Node3D
## Gulls that circle over a place and flap now and then.

@export var count: int = 9
@export var circle: float = 60.0
@export var speed: float = 8.0

var _time: float = 0.0
var _birds: Array[Node3D] = []


func _ready() -> void:
	add_child(Sounds.place("gulls", 0.5, 350.0))
	for i: int in count:
		var bird: Node3D = Node3D.new()
		for part: String in ["GullBody", "GullLeft", "GullRight"]:
			var mesh: MeshInstance3D = Props.make(part)
			mesh.visibility_range_end = 700.0
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bird.add_child(mesh)
		add_child(bird)
		_birds.append(bird)


func _process(delta: float) -> void:
	_time += delta
	for i: int in _birds.size():
		var far: float = circle * (0.5 + 0.1 * (i % 6))
		var turn: float = _time * speed / far + i * 2.4
		var bird: Node3D = _birds[i]
		bird.position = Vector3(cos(turn) * far, 4.0 * sin(_time * 0.3 + i) + i * 1.7, sin(turn) * far)
		bird.rotation = Vector3(0.0, PI - turn, -0.35)
		var flap: float = sin(_time * 9.0 + i) * smoothstep(-0.2, 0.4, sin(_time * 0.7 + i * 1.9))
		(bird.get_child(1) as Node3D).rotation.z = -flap * 0.6 - 0.1
		(bird.get_child(2) as Node3D).rotation.z = flap * 0.6 + 0.1
