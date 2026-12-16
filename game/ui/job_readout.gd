class_name JobReadout
extends Label
## Shows what you carry, where it goes and how long you have.

@export var deliveries: Deliveries


func _process(_delta: float) -> void:
	var job: Job = deliveries.job()
	match deliveries.state:
		Deliveries.State.OFFERED:
			text = "%s for %s" % [job.what, job.to]
			text += "\nPress E to load it" if deliveries.can_use() else "\nPick it up on %s" % job.from
		Deliveries.State.CARRYING:
			var left: int = ceili(deliveries.time_left)
			@warning_ignore("integer_division")
			text = "%s to %s\n%d:%02d left" % [job.what, job.to, left / 60, left % 60]
			if deliveries.can_use():
				text += "\nPress E to unload"
		Deliveries.State.FAILED:
			text = "%s: not delivered\nPress R to try again" % job.what
	if deliveries.completed_count > 0:
		text += "\nDelivered: %d" % deliveries.completed_count
