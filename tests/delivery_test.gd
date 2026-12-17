extends GdUnitTestSuite
## Takes a job, completes it and fails it, without flying.

var _deliveries: Deliveries
var _plane: SmallPlane
var _events: Array[String] = []


func before_test() -> void:
	_events.clear()
	var field: Node3D = auto_free(load("res://game/field/field.tscn").instantiate())
	add_child(field)
	_plane = auto_free(load("res://game/plane/plane.tscn").instantiate())
	for called: String in ["Here", "There"]:
		var place: DeliveryPlace = auto_free(DeliveryPlace.new())
		place.place_name = called
		add_child(place)
		place.position.x = 0.0 if called == "Here" else 500.0
	_plane.position = Vector3(0.0, 1.21, 0.0)
	add_child(_plane)
	_deliveries = auto_free(Deliveries.new())
	_deliveries.plane = _plane
	for from_here: bool in [true, false]:
		var job: Job = Job.new()
		job.from = "Here" if from_here else "There"
		job.to = "There" if from_here else "Here"
		job.fragile = true
		job.minutes = 5.0
		_deliveries.jobs.append(job)
	add_child(_deliveries)
	_deliveries.accepted.connect(func(_job: Job) -> void: _events.append("accepted"))
	_deliveries.completed.connect(func(_job: Job) -> void: _events.append("completed"))
	_deliveries.failed.connect(func(_job: Job, _reason: String) -> void: _events.append("failed"))
	await _wait(0.3)


func test_a_delivery_can_be_accepted_and_completed() -> void:
	_deliveries.use()
	assert_int(_deliveries.state).is_equal(Deliveries.State.CARRYING)
	# Unloading in the wrong place does nothing.
	_deliveries.use()
	assert_array(_events).is_equal(["accepted"])
	_plane.put_at(Transform3D(Basis.IDENTITY, Vector3(500.0, 1.21, 0.0)))
	await _wait(0.3)
	_deliveries.use()
	assert_array(_events).is_equal(["accepted", "completed"])
	assert_int(_deliveries.completed_count).is_equal(1)
	# The next job starts here.
	assert_str(_deliveries.job().from).is_equal("There")
	assert_bool(_deliveries.can_use()).is_true()


func test_it_fails_when_the_plane_breaks_and_can_be_tried_again() -> void:
	_deliveries.use()
	_plane.break_down("Test")
	assert_array(_events).is_equal(["accepted", "failed"])
	_plane.put_at(Transform3D(Basis.IDENTITY, Vector3(0.0, 1.21, 0.0)))
	_deliveries.offer_again()
	await _wait(0.3)
	assert_bool(_deliveries.can_use()).is_true()


func test_it_fails_when_time_runs_out() -> void:
	_deliveries.use()
	_deliveries.time_left = 0.1
	await _wait(0.3)
	assert_array(_events).is_equal(["accepted", "failed"])


func test_fragile_things_break_in_a_rough_landing() -> void:
	_deliveries.use()
	_plane.touched_down.emit(1.0)
	assert_int(_deliveries.state).is_equal(Deliveries.State.CARRYING)
	_plane.touched_down.emit(3.0)
	assert_int(_deliveries.state).is_equal(Deliveries.State.FAILED)


func _wait(seconds: float) -> void:
	for i: int in roundi(seconds * 120.0):
		await get_tree().physics_frame
