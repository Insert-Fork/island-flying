extends GdUnitTestSuite
## Checks the views of the plane.

var _main: Node3D
var _camera: ChaseCamera
var _plane: SmallPlane


func before_test() -> void:
	_main = auto_free(load("res://game/main.tscn").instantiate())
	add_child(_main)
	_camera = _main.get_node("ChaseCamera")
	_plane = _main.get_node("Plane")


func test_c_goes_through_every_view_and_back() -> void:
	var places: Array[Vector3] = []
	for i: int in ChaseCamera.View.size():
		places.append(_plane.to_local(_camera.global_position))
		await _press_c()
	assert_int(_camera.view).is_equal(ChaseCamera.View.BEHIND)
	assert_float(places[0].z).is_greater(5.0)
	assert_float(places[ChaseCamera.View.COCKPIT].length()).is_less(1.0)
	assert_float(places[ChaseCamera.View.NOSE].z).is_less(-0.5)
	assert_float(places[ChaseCamera.View.BESIDE].x).is_less(-5.0)
	assert_bool((_plane.get_node("Cockpit") as Node3D).visible).is_false()


func test_drag_looks_around_and_comes_back() -> void:
	_drag(true, 300.0)
	await get_tree().process_frame
	assert_float(absf(_camera.global_basis.z.x)).is_greater(0.5)
	_drag(false, 0.0)
	for i: int in 240:
		await get_tree().physics_frame
	assert_float(absf(_camera.global_basis.z.x)).is_less(0.05)


func _press_c() -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = KEY_C
		event.pressed = pressed
		_camera.get_viewport().push_input(event)
	await get_tree().process_frame


## Goes straight to the camera, because the test window keeps mouse clicks for itself.
func _drag(pressed: bool, sideways: float) -> void:
	var button: InputEventMouseButton = InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = pressed
	_camera._unhandled_input(button)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.relative = Vector2(sideways, 0.0)
	_camera._unhandled_input(motion)
