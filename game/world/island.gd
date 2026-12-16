class_name Island
extends StaticBody3D
## Builds an island from a few numbers: the ground, what you can land on and what grows there.
##
## Both shapes are our own: a low crescent around a lagoon, and a tall cone with a broken top.

enum Shape { CRESCENT, CONE }

@export var shape: Shape = Shape.CRESCENT
## From the middle of the island to where the coast would be without bays, in metres.
@export var radius: float = 900.0
## Height of the highest point, in metres.
@export var peak: float = 60.0
## Half the width of the land in the crescent, in metres.
@export var land_width: float = 190.0
## Side of each square of ground, in metres. Smaller is smoother and slower to build.
@export var square: float = 8.0
## Side of the whole piece of ground, sea floor included, in metres.
@export var ground_size: float = 2880.0
@export var variety: int = 1

@export_group("Runway")
@export var runway: Runway
## Flat ground on each side of the middle of the runway, in metres.
@export var flat_width: float = 85.0
## Distance to go from flat ground to the shape of the island, in metres.
@export var flat_edge: float = 90.0

@export_group("Nature")
@export var ground_material: Material
@export var palms: int = 900
@export var trees: int = 1000
@export var bushes: int = 500
@export var rocks: int = 150
## Trees don't grow above this height, in metres.
@export var tree_line: float = 190.0

var _noise: FastNoiseLite = FastNoiseLite.new()
var _per_side: int
var _heights: PackedFloat32Array
var _runway_place: Transform3D
var _runway_length: float


func _ready() -> void:
	_noise.seed = variety
	_noise.frequency = 0.0022
	_noise.fractal_octaves = 4
	_runway_place = (global_transform.affine_inverse() * runway.global_transform).affine_inverse()
	_runway_length = runway.length
	_per_side = int(ground_size / square) + 1
	_build_ground()
	_plant()


## Height of the ground above the sea, in metres, at a place in the world.
func height_at(place: Vector3) -> float:
	var local: Vector3 = to_local(place)
	return global_position.y + shape_height(local.x, local.z)


## Height at a place on the island, before it's turned into squares.
func shape_height(x: float, z: float) -> float:
	var coast: float = _distance_from_coast(x, z)
	var from_flat: float = _distance_from_flat(x, z)
	# The runway always has land under it.
	coast = maxf(coast, 70.0 - from_flat)
	var height: float
	if coast < 0.0:
		height = maxf(coast * 0.13, -30.0)
	else:
		height = minf(coast * 0.06, 4.5) + _inland(x, z) * smoothstep(20.0, 190.0, coast)
	var level: float = runway.position.y - position.y
	return lerpf(level, height, smoothstep(0.0, flat_edge, from_flat))


## How much the ground leans at a place: 0 is flat and 1 is a wall.
func slope_at(x: float, z: float) -> float:
	var dx: float = shape_height(x + 4.0, z) - shape_height(x - 4.0, z)
	var dz: float = shape_height(x, z + 4.0) - shape_height(x, z - 4.0)
	return 1.0 - Vector3(-dx, 8.0, -dz).normalized().y


func _distance_from_coast(x: float, z: float) -> float:
	var out: float = Vector2(x, z).length()
	var bays: float = _noise.get_noise_2d(x, z)
	if shape == Shape.CONE:
		return radius + bays * 260.0 - out
	var turn: float = absf(atan2(z, x))
	var width: float = land_width * (1.0 - 1.5 * smoothstep(1.75, 2.55, turn))
	return width - absf(out - radius) + bays * 130.0


func _inland(x: float, z: float) -> float:
	var out: float = Vector2(x, z).length()
	var rough: float = _noise.get_noise_2d(x * 2.5 + 900.0, z * 2.5)
	if shape == Shape.CRESCENT:
		var turn: float = absf(atan2(z, x))
		var hills: float = exp(-pow((turn - 1.45) / 0.42, 2.0))
		if z < 0.0:
			hills *= 0.55
		return maxf(peak * hills * (1.0 + rough * 0.7) + rough * 5.0, 0.0)
	var rise: float = clampf(1.0 - out / (radius * 0.92), 0.0, 1.0)
	var turn: Vector2 = Vector2(x, z) / maxf(out, 1.0)
	var valleys: float = absf(_noise.get_noise_3d(turn.x * 520.0, turn.y * 520.0, out * 0.35))
	var cone: float = peak * pow(rise, 1.8) * (1.0 - valleys * 0.55 * (1.0 - rise * rise)) + rough * 14.0 * rise
	# A lower shoulder to the west, so it looks different from every side.
	cone += peak * 0.30 * exp(-Vector2(x + radius * 0.48, z + radius * 0.2).length_squared() / 36000.0)
	# The top fell in, and one side of the rim is missing.
	var crater: float = radius * 0.12
	if out < crater * 1.6:
		var rim: float = peak * pow(1.0 - crater / (radius * 0.92), 1.8)
		var bowl: float = rim - 48.0 * (1.0 - pow(minf(out / crater, 1.0), 2.0))
		bowl -= 34.0 * smoothstep(0.3, 1.0, Vector2(x, z).normalized().dot(Vector2(0.5, 0.86)))
		cone = lerpf(bowl, cone, smoothstep(crater * 0.95, crater * 1.6, out))
	return maxf(cone, 0.0)


## Distance to the flat ground around the runway. 0 is on it.
func _distance_from_flat(x: float, z: float) -> float:
	var place: Vector3 = _runway_place * Vector3(x, 0.0, z)
	var aside: float = maxf(absf(place.x) - flat_width, 0.0)
	var along: float = maxf(absf(place.z) - _runway_length * 0.5 - 30.0, 0.0)
	return Vector2(aside, along).length()


func _build_ground() -> void:
	var count: int = _per_side * _per_side
	_heights.resize(count)
	var places: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	places.resize(count)
	normals.resize(count)
	var half: float = ground_size * 0.5
	for row: int in _per_side:
		for column: int in _per_side:
			var x: float = column * square - half
			var z: float = row * square - half
			var i: int = row * _per_side + column
			_heights[i] = shape_height(x, z)
			places[i] = Vector3(x, _heights[i], z)
	for row: int in _per_side:
		for column: int in _per_side:
			var i: int = row * _per_side + column
			var left: float = _heights[i - 1 if column > 0 else i]
			var right: float = _heights[i + 1 if column < _per_side - 1 else i]
			var up: float = _heights[i - _per_side if row > 0 else i]
			var down: float = _heights[i + _per_side if row < _per_side - 1 else i]
			normals[i] = Vector3(left - right, 2.0 * square, up - down).normalized()
	var corners: PackedInt32Array = PackedInt32Array()
	for row: int in _per_side - 1:
		for column: int in _per_side - 1:
			var i: int = row * _per_side + column
			# Squares far under water are never seen.
			if maxf(maxf(_heights[i], _heights[i + 1]),
					maxf(_heights[i + _per_side], _heights[i + _per_side + 1])) < -29.0:
				continue
			corners.append_array([i, i + 1, i + _per_side, i + 1, i + _per_side + 1, i + _per_side])
	var parts: Array = []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = places
	parts[Mesh.ARRAY_NORMAL] = normals
	parts[Mesh.ARRAY_INDEX] = corners
	var ground: ArrayMesh = ArrayMesh.new()
	ground.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	ground.surface_set_material(0, ground_material)
	var seen: MeshInstance3D = MeshInstance3D.new()
	seen.name = "Ground"
	seen.mesh = ground
	add_child(seen)
	var solid: CollisionShape3D = CollisionShape3D.new()
	solid.name = "Solid"
	solid.shape = ground.create_trimesh_shape()
	add_child(solid)


func _plant() -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = variety
	_scatter("Palm", palms, dice, 1.6, 9.0, 0.09, 2200.0)
	_scatter("Tree", trees, dice, 7.0, tree_line, 0.14, 2600.0)
	_scatter("Bush", bushes, dice, 3.0, tree_line + 60.0, 0.2, 900.0)
	_scatter("Rock", rocks, dice, 0.3, 1000.0, 0.6, 1200.0)


func _scatter(model: String, count: int, dice: RandomNumberGenerator,
		lowest: float, highest: float, steepest: float, visible_to: float) -> void:
	var found: Array[Transform3D] = []
	var half: float = ground_size * 0.5
	var tries: int = count * 14
	while found.size() < count and tries > 0:
		tries -= 1
		var x: float = dice.randf_range(-half, half)
		var z: float = dice.randf_range(-half, half)
		# They grow in groups.
		if _noise.get_noise_2d(x * 4.0, z * 4.0 + 5000.0) < dice.randf_range(-0.25, 0.3):
			continue
		var height: float = shape_height(x, z)
		if height < lowest or height > highest or _distance_from_flat(x, z) < 25.0:
			continue
		if _is_on_the_way_down(x, z):
			continue
		if slope_at(x, z) > steepest or _is_taken(Vector3(x, height, z)):
			continue
		var size: float = dice.randf_range(0.75, 1.3)
		var turned: Basis = Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * size)
		found.append(Transform3D(turned, Vector3(x, height, z)))
	# One group for each part of the island, so only the ones in view are drawn.
	var groups: Dictionary[Vector2i, Array] = {}
	for place: Transform3D in found:
		var part: Vector2i = Vector2i((Vector2(place.origin.x, place.origin.z) / 360.0).floor())
		if not groups.has(part):
			groups[part] = []
		groups[part].append(place)
	for part: Vector2i in groups:
		var places: Array[Transform3D] = []
		places.assign(groups[part])
		add_child(Props.many(model, places, visible_to))


## True in front of the ends of the runway, where planes come in low.
func _is_on_the_way_down(x: float, z: float) -> bool:
	var place: Vector3 = _runway_place * Vector3(x, 0.0, z)
	var away: float = absf(place.z) - _runway_length * 0.5
	return away > 0.0 and away < 700.0 and absf(place.x) < 45.0 + away * 0.08


func _is_taken(place: Vector3) -> bool:
	for child: Node in get_children():
		if child is Building and (child as Building).position.distance_to(place) < 14.0 + (child as Building).room:
			return true
	return false
