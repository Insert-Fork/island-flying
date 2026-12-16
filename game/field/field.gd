extends Node3D
## A flat place to learn to fly until the islands exist.

## Posts around the field, so you can tell how you're turning.
@export var post_count: int = 24
## Distance from the middle of the field to the posts, in metres.
@export var post_distance: float = 700.0

@onready var _posts: MultiMeshInstance3D = $Posts


func _ready() -> void:
	var posts: MultiMesh = _posts.multimesh
	posts.instance_count = post_count
	for i: int in post_count:
		var place: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * i / post_count)
		posts.set_instance_transform(i, Transform3D(Basis.IDENTITY, place * post_distance + Vector3.UP * 10.0))
