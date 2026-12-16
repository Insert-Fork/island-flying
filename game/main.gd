extends Node3D
## The game: one plane, two islands and whoever flies between them.
## R, or Start on a gamepad, puts the plane back where the job starts. L, or pressing the right stick,
## starts in the air, on the way down to that runway. H hides the help.

## Going down slower than these when you touch the ground is a perfect or a good landing.
@export var perfect_landing: float = 0.8
@export var good_landing: float = 2.0

@export_group("Final approach")
## How far from the touchdown point it starts, in metres. 1852 is one nautical mile.
@export var approach_distance: float = 1852.0
## From the end of the runway to the touchdown point, in metres.
@export var touchdown_distance: float = 100.0

@onready var _plane: SmallPlane = $Plane
@onready var _messages: Messages = $Screen/Messages
@onready var _help: Label = $Screen/Help
@onready var _deliveries: Deliveries = $Deliveries
@onready var _start: Transform3D = _plane.global_transform
@onready var _accepted: AudioStreamPlayer = Sounds.once("accepted", 0.5)
@onready var _delivered: AudioStreamPlayer = Sounds.once("delivered", 0.6)
@onready var _failed: AudioStreamPlayer = Sounds.once("failed", 0.5)


func _ready() -> void:
	# Keeps the thin lines on the plane from flickering.
	get_viewport().msaa_3d = Viewport.MSAA_4X
	_plane.touched_down.connect(_on_plane_touched_down)
	_plane.broke.connect(_on_plane_broke)
	for player: AudioStreamPlayer in [_accepted, _delivered, _failed]:
		add_child(player)
	_deliveries.accepted.connect(_on_job_accepted)
	_deliveries.completed.connect(_on_job_completed)
	_deliveries.failed.connect(_on_job_failed)


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	var pressed_key: Key = key.physical_keycode if key != null and key.pressed and not key.echo else KEY_NONE
	if pressed_key == KEY_R or (button != null and button.pressed and button.button_index == JOY_BUTTON_START):
		start_again()
	elif pressed_key == KEY_L or (button != null and button.pressed and button.button_index == JOY_BUTTON_RIGHT_STICK):
		start_on_approach()
	elif pressed_key == KEY_H:
		_help.visible = not _help.visible


## Puts the plane back where the job starts, and offers it again if you failed.
func start_again() -> void:
	var from: DeliveryPlace = _deliveries.place(_deliveries.job().from)
	_plane.put_at(from.start.global_transform if from != null else _start)
	_deliveries.offer_again()
	_messages.clear()


## Puts the plane in the air, coming down to the runway where the job starts. What you carried stays behind.
func start_on_approach() -> void:
	var from: DeliveryPlace = _deliveries.place(_deliveries.job().from)
	var runway: Runway = from.get_parent() as Runway if from != null else null
	if runway == null:
		return
	var wind: Wind = get_tree().get_first_node_in_group(&"wind") as Wind
	var blown: Vector3 = wind.steady_at(runway.global_position) if wind != null else Vector3.ZERO
	var touch: Transform3D = runway.touchdown(blown, touchdown_distance)
	_deliveries.offer_again()
	_plane.put_on_approach(touch, approach_distance)
	_messages.say("Final approach to %s, runway %s" % [from.place_name, runway.number_for(touch)])


func _on_plane_touched_down(sink: float) -> void:
	if _plane.is_broken or sink > _plane.hardest_landing:
		return
	if sink < perfect_landing:
		_messages.say("Perfect landing")
	elif sink < good_landing:
		_messages.say("Good landing")
	else:
		_messages.say("Rough landing")


func _on_plane_broke(reason: String) -> void:
	_messages.say("%s\nPress R to start again." % reason, true)


func _on_job_accepted(job: Job) -> void:
	_accepted.play()
	_messages.say(job.why)


func _on_job_completed(job: Job) -> void:
	_delivered.play()
	_messages.say("%s delivered. Thank you!" % job.what)


func _on_job_failed(_job: Job, reason: String) -> void:
	_failed.play()
	if not _plane.is_broken:
		_messages.say("%s\nPress R to try again." % reason, true)
