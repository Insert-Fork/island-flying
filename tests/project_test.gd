extends GdUnitTestSuite
## Checks that every game can rely on. Add your own test files next to this one.


func test_uses_the_shared_setup() -> void:
	assert_str(ProjectSettings.get_setting("physics/3d/physics_engine")).is_equal("Jolt Physics")
	assert_int(ProjectSettings.get_setting("physics/common/physics_ticks_per_second")).is_equal(120)
	assert_str(ProjectSettings.get_setting("rendering/renderer/rendering_method")).is_equal("forward_plus")


func test_main_scene_opens() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var packed: PackedScene = load(path)
	assert_object(packed).is_not_null()
	var scene: Node = auto_free(packed.instantiate())
	add_child(scene)
	assert_bool(scene.is_inside_tree()).is_true()
