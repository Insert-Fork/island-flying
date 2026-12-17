class_name Deliveries
extends Node
## Gives you one job after another. You take it, and then you complete it or fail it.

signal accepted(job: Job)
signal completed(job: Job)
signal failed(job: Job, reason: String)

enum State { OFFERED, CARRYING, FAILED }

@export var plane: SmallPlane
@export var jobs: Array[Job] = []
## Touching the ground faster than this breaks fragile things, in metres per second.
@export var fragile_limit: float = 2.0

var state: State = State.OFFERED
## Time left for this job, in seconds.
var time_left: float = 0.0
var completed_count: int = 0

var _number: int = 0


func _ready() -> void:
	plane.broke.connect(func(_reason: String) -> void: fail("It was lost with the plane."))
	plane.touched_down.connect(_on_touched_down)
	_show_places.call_deferred()


func _physics_process(delta: float) -> void:
	if state != State.CARRYING:
		return
	time_left -= delta
	if time_left <= 0.0:
		fail("It took too long.")


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	var pad: InputEventJoypadButton = event as InputEventJoypadButton
	if ((key != null and key.pressed and not key.echo and key.physical_keycode == KEY_E)
			or (pad != null and pad.pressed and pad.button_index == JOY_BUTTON_B)):
		use()


func job() -> Job:
	return jobs[_number % jobs.size()]


## Where you have to go now: to load, or to unload.
func next_place() -> DeliveryPlace:
	return place(job().to if state == State.CARRYING else job().from)


func place(called: String) -> DeliveryPlace:
	for node: Node in get_tree().get_nodes_in_group(&"delivery_places"):
		if (node as DeliveryPlace).place_name == called:
			return node as DeliveryPlace
	return null


## True when you can load or unload right now.
func can_use() -> bool:
	return state != State.FAILED and next_place() != null and next_place().has(plane)


## Loads or unloads, if you've stopped at the right place.
func use() -> void:
	if not can_use():
		return
	if state == State.OFFERED:
		state = State.CARRYING
		time_left = job().minutes * 60.0
		accepted.emit(job())
	else:
		var done: Job = job()
		completed_count += 1
		_number += 1
		state = State.OFFERED
		completed.emit(done)
	_show_places()


## Loses what you carry. Nothing happens if you carry nothing.
func fail(reason: String) -> void:
	if state != State.CARRYING:
		return
	state = State.FAILED
	failed.emit(job(), reason)
	_show_places()


## Offers the same job again after failing it.
func offer_again() -> void:
	state = State.OFFERED
	_show_places()


func _on_touched_down(sink: float) -> void:
	if job().fragile and sink > fragile_limit:
		fail("They broke in the landing.")


func _show_places() -> void:
	if plane.model != null and plane.model.loads.has("cargo"):
		plane.model.loads["cargo"] = job().weight if state == State.CARRYING else 0.0
		plane.model.weigh()
	for node: Node in get_tree().get_nodes_in_group(&"delivery_places"):
		var here: DeliveryPlace = node as DeliveryPlace
		here.is_expecting = state != State.FAILED and here == next_place()
		here.show_crate(state != State.CARRYING and here.place_name == job().from)
