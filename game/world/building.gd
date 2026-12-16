class_name Building
extends Node3D
## A model that stands on an island, at the height of the ground.

@export var model: String = "HouseA"
## Extra free space around it, in metres.
@export var room: float = 0.0


func _ready() -> void:
	add_child(Props.make(model))
	# The island above builds its ground after this, so ask for the height once it's done.
	_stand.call_deferred()


func _stand() -> void:
	var island: Island = get_parent() as Island
	if island == null:
		return
	position.y = island.shape_height(position.x, position.z)
