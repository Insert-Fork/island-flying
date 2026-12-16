class_name Props
## Gives out the models in props.glb by name: trees, houses, boats and the rest.

const MODELS: PackedScene = preload("res://game/world/props/props.glb")

static var _meshes: Dictionary[String, Mesh] = {}


static func mesh(model: String) -> Mesh:
	if _meshes.is_empty():
		var all: Node = MODELS.instantiate()
		for part: Node in all.find_children("*", "MeshInstance3D"):
			_meshes[String(part.name)] = (part as MeshInstance3D).mesh
		all.free()
	return _meshes[model]


## A single model, ready to add to the scene.
static func make(model: String) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.name = model
	part.mesh = mesh(model)
	return part


## Many copies of one model, drawn together.
static func many(model: String, places: Array[Transform3D], visible_to: float = 0.0) -> MultiMeshInstance3D:
	var copies: MultiMesh = MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	copies.mesh = mesh(model)
	copies.instance_count = places.size()
	for i: int in places.size():
		copies.set_instance_transform(i, places[i])
	var group: MultiMeshInstance3D = MultiMeshInstance3D.new()
	group.name = model + "s"
	group.multimesh = copies
	group.visibility_range_end = visible_to
	return group
