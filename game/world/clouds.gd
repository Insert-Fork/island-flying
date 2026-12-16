class_name Clouds
extends Node3D
## Clouds that drift with the wind. When one gets too far it comes back on the other side.

@export var count: int = 70
## They're spread over a square this big around this node, in metres.
@export var spread: float = 14000.0
@export var lowest: float = 560.0
@export var highest: float = 900.0
@export var material: ShaderMaterial

var _groups: Array[MultiMesh] = []
var _places: Array[Array] = []
var _drift: Vector3 = Vector3.ZERO
var _wait: float = 0.0


func _ready() -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 12
	for kind: int in 3:
		var places: Array[Transform3D] = []
		@warning_ignore("integer_division")
		for i: int in count / 3:
			var size: float = dice.randf_range(1.6, 4.6)
			var turned: Basis = Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3(size, size * 0.8, size))
			places.append(Transform3D(turned, Vector3(dice.randf_range(-0.5, 0.5) * spread,
				dice.randf_range(lowest, highest), dice.randf_range(-0.5, 0.5) * spread)))
		var group: MultiMeshInstance3D = Props.many("Cloud%d" % kind, places)
		group.material_override = material
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.custom_aabb = AABB(Vector3(-spread, 0.0, -spread), Vector3(spread * 2.0, 2000.0, spread * 2.0))
		add_child(group)
		_groups.append(group.multimesh)
		_places.append(places)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.05
	var wind: Wind = get_tree().get_first_node_in_group(&"wind") as Wind
	if wind == null:
		return
	_drift += wind.steady_at(Vector3(0.0, 700.0, 0.0)) * 0.05
	for kind: int in _groups.size():
		for i: int in _places[kind].size():
			var place: Transform3D = _places[kind][i]
			place.origin.x = wrapf(place.origin.x + _drift.x, -spread * 0.5, spread * 0.5)
			place.origin.z = wrapf(place.origin.z + _drift.z, -spread * 0.5, spread * 0.5)
			_groups[kind].set_instance_transform(i, place)
