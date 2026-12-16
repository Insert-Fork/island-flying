extends Control
## The first scene. It shows the name of the game until there's something to play.

@onready var _title: Label = $Title


func _ready() -> void:
	_title.text = ProjectSettings.get_setting("application/config/name")
