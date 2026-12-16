class_name Props
## Gives out the models in props.glb by name: trees, houses, boats and the rest.

const MODELS: PackedScene = preload("res://game/world/props/props.glb")

## Glass of the houses, which lights up at night.
static var _windows: Array[StandardMaterial3D] = []
static var _meshes: Dictionary[String, Mesh] = {}


static func mesh(model: String) -> Mesh:
	if _meshes.is_empty():
		var all: Node = MODELS.instantiate()
		for part: Node in all.find_children("*", "MeshInstance3D"):
			var model_mesh: Mesh = (part as MeshInstance3D).mesh
			_meshes[String(part.name)] = model_mesh
			for i: int in model_mesh.get_surface_count():
				var paint: StandardMaterial3D = model_mesh.surface_get_material(i) as StandardMaterial3D
				if paint != null and paint.resource_name == "window" and not _windows.has(paint):
					_windows.append(paint)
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


## Turns the lights in the houses on and off: 0 is day and 1 is night.
static func light_windows(darkness: float) -> void:
	for glass: StandardMaterial3D in _windows:
		glass.emission_enabled = darkness > 0.02
		glass.emission = Color(1.0, 0.72, 0.36)
		glass.emission_energy_multiplier = 1.6 * darkness
