class_name DeliveryPlace
extends Node3D
## A place next to a runway where somebody waits for what you carry.

@export var place_name: String = "Crescent"
## You're close enough inside this circle, in metres.
@export var radius: float = 30.0
## Where a plane starts from here.
@export var start: Node3D
## True while somebody here expects you.
var is_expecting: bool = false:
	set(value):
		is_expecting = value
		if _ring != null:
			_ring.visible = value

var _ring: MeshInstance3D
var _person: Node3D
var _arm: Node3D
var _crate: Node3D
var _time: float = 0.0


func _ready() -> void:
	add_to_group(&"delivery_places")
	_person = Node3D.new()
	_person.add_child(Props.make("Person"))
	_arm = Props.make("PersonArm")
	_arm.position = Vector3(0.22, 1.38, 0.0)
	_person.add_child(_arm)
	add_child(_person)
	_crate = Props.make("Crate")
	_crate.position = Vector3(1.6, 0.0, 0.6)
	add_child(_crate)
	_add_ring()


func _process(delta: float) -> void:
	_time += delta
	var wanted: float = -0.35 + 0.4 * sin(_time * 8.0) if is_expecting else -2.85
	_arm.rotation.z = lerpf(_arm.rotation.z, wanted, 1.0 - exp(-8.0 * delta))
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var away: Vector3 = camera.global_position - _person.global_position
	if Vector2(away.x, away.z).length() > 0.5:
		_person.global_rotation.y = atan2(-away.x, -away.z)


## True when the plane has stopped close enough to load or unload.
func has(plane: SmallPlane) -> bool:
	var away: Vector3 = plane.global_position - global_position
	return (Vector2(away.x, away.z).length() < radius and plane.is_on_ground()
		and plane.linear_velocity.length() < 1.5 and not plane.is_broken)


func show_crate(shown: bool) -> void:
	_crate.visible = shown


func _add_ring() -> void:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = Color(0.94, 0.42, 0.18)
	paint.emission_enabled = true
	paint.emission = Color(0.94, 0.42, 0.18)
	paint.emission_energy_multiplier = 0.5
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = radius - 0.35
	torus.outer_radius = radius + 0.35
	torus.rings = 72
	torus.ring_segments = 6
	torus.material = paint
	_ring = MeshInstance3D.new()
	_ring.mesh = torus
	_ring.scale.y = 0.3
	_ring.position.y = 0.08
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = is_expecting
	add_child(_ring)
