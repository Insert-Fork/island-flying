extends GdUnitTestSuite
## Checks that planes can use both islands.

static var _world: Node3D


func before() -> void:
	_world = load("res://game/world/world.tscn").instantiate()
	get_tree().root.add_child(_world)
	for i: int in 3:
		await get_tree().physics_frame


func after() -> void:
	_world.queue_free()


func test_runways_are_flat_solid_and_above_the_sea() -> void:
	for runway: Runway in [_world.get_node("HomeRunway"), _world.get_node("SummitRunway")]:
		for along: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
			for aside: float in [-0.5, 0.0, 0.5]:
				var place: Vector3 = runway.to_global(Vector3(aside * runway.width, 0.0, along * runway.length))
				var ground: float = _ground_below(place)
				assert_float(ground).is_equal_approx(runway.global_position.y, 0.1)
				assert_float(ground).is_greater(3.0)


func test_the_way_down_to_each_runway_is_clear() -> void:
	for runway: Runway in [_world.get_node("HomeRunway"), _world.get_node("SummitRunway")]:
		for end: float in [-1.0, 1.0]:
			for away: float in [50.0, 150.0, 300.0, 600.0]:
				var place: Vector3 = runway.to_global(Vector3(0.0, 0.0, end * (runway.length * 0.5 + away)))
				var limit: float = runway.global_position.y + 4.0 + away * 0.07
				assert_float(_ground_below(place)).is_less(limit)


func test_islands_have_different_outlines() -> void:
	var crescent: Island = _world.get_node("Crescent")
	var summit: Island = _world.get_node("Summit")
	assert_float(_highest(summit)).is_greater(_highest(crescent) * 3.0)
	# There's a lagoon in the middle of one and a mountain in the middle of the other.
	assert_float(crescent.shape_height(0.0, 0.0)).is_less(-10.0)
	assert_float(summit.shape_height(0.0, 0.0)).is_greater(150.0)


func _highest(island: Island) -> float:
	var best: float = -100.0
	for x: int in range(-1000, 1001, 50):
		for z: int in range(-1000, 1001, 50):
			best = maxf(best, island.shape_height(x, z))
	return best


func _ground_below(place: Vector3) -> float:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		Vector3(place.x, 1000.0, place.z), Vector3(place.x, -100.0, place.z))
	var hit: Dictionary = _world.get_world_3d().direct_space_state.intersect_ray(ray)
	return (hit["position"] as Vector3).y if not hit.is_empty() else -100.0
