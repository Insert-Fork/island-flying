class_name Runway
extends Node3D
## A runway with its paint and its lights. It points along its own -Z.

@export var length: float = 800.0
@export var width: float = 24.0
## The numbers at each end: the first is what you read when flying along -Z.
@export var numbers: PackedStringArray = ["36", "18"]
## Where planes park, from the middle of the runway.
@export var apron_place: Vector2 = Vector2(48.0, 300.0)
@export var apron_size: Vector2 = Vector2(50.0, 90.0)
@export var tarmac: Material
@export var paint: Material
@export var lights: Material


func _ready() -> void:
	_add_sheet(Vector2.ZERO, Vector2(width, length), 0.05, tarmac)
	_add_sheet(apron_place, apron_size, 0.05, tarmac)
	# The way from the apron to the runway.
	_add_sheet(Vector2(apron_place.x * 0.5, apron_place.y), Vector2(apron_place.x + 4.0, 14.0)
		if apron_place.x > 0.0 else Vector2(-apron_place.x + 4.0, 14.0), 0.045, tarmac)
	for end: float in [-1.0, 1.0]:
		for i: int in 8:
			_add_sheet(Vector2((i - 3.5) * width / 9.0, end * (length * 0.5 - 14.0)), Vector2(1.3, 18.0), 0.09, paint)
		for side: float in [-1.0, 1.0]:
			_add_sheet(Vector2(side * 5.0, end * (length * 0.5 - 110.0)), Vector2(2.6, 26.0), 0.09, paint)
		var number: Label3D = Label3D.new()
		number.text = numbers[0 if end > 0.0 else 1]
		number.font_size = 256
		number.outline_size = 0
		number.pixel_size = 0.045
		number.position = Vector3(0.0, 0.1, end * (length * 0.5 - 36.0))
		number.rotation = Vector3(-PI * 0.5, 0.0 if end > 0.0 else PI, 0.0)
		number.modulate = Color(0.93, 0.93, 0.9)
		number.shaded = true
		add_child(number)
	var dashes: int = int((length - 130.0) / 40.0)
	for i: int in dashes:
		_add_sheet(Vector2(0.0, (i - (dashes - 1) * 0.5) * 40.0), Vector2(0.6, 22.0), 0.09, paint)
	_add_lights()


## Where planes touch down, pointing the way they land. It chooses the end where the wind comes from ahead.
func touchdown(wind: Vector3, from_the_end: float) -> Transform3D:
	var turn: float = PI if wind.dot(-global_basis.z) > 0.0 else 0.0
	return global_transform * Transform3D(Basis(Vector3.UP, turn),
		Vector3(0.0, 0.0, (length * 0.5 - from_the_end) * (-1.0 if turn > 0.0 else 1.0)))


## What's painted at the end where you land, when you land pointing this way.
func number_for(touch: Transform3D) -> String:
	return numbers[0 if touch.basis.z.dot(global_basis.z) > 0.0 else 1]


func _add_sheet(middle: Vector2, size: Vector2, height: float, material: Material) -> void:
	var sheet: PlaneMesh = PlaneMesh.new()
	sheet.size = size
	sheet.material = material
	var seen: MeshInstance3D = MeshInstance3D.new()
	seen.mesh = sheet
	seen.position = Vector3(middle.x, height, middle.y)
	seen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(seen)


func _add_lights() -> void:
	var bulb: SphereMesh = SphereMesh.new()
	bulb.radius = 0.18
	bulb.height = 0.36
	bulb.radial_segments = 8
	bulb.rings = 4
	bulb.material = lights
	var copies: MultiMesh = MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	copies.mesh = bulb
	var pairs: int = int(length / 40.0) + 1
	copies.instance_count = pairs * 2
	for i: int in pairs:
		for side: int in 2:
			var place: Vector3 = Vector3((side - 0.5) * (width + 2.0), 0.2, (i / float(pairs - 1) - 0.5) * length)
			copies.set_instance_transform(i * 2 + side, Transform3D(Basis.IDENTITY, place))
	var group: MultiMeshInstance3D = MultiMeshInstance3D.new()
	group.name = "Lights"
	group.multimesh = copies
	add_child(group)
