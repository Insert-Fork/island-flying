class_name FlightEffects
extends Node3D
## Trails from the wing tips in hard turns, smoke from the tyres and the engine, and spray from the sea.

## Trails start when the plane feels this many times its own weight.
@export var trail_load: float = 1.25
## How long a trail lasts, in seconds.
@export var trail_time: float = 1.4
@export var trail_width: float = 0.1
@export var tips: Array[Vector3] = [Vector3(-5.35, 1.05, 0.5), Vector3(5.35, 1.05, 0.5)]

var _strength: float = 0.0
## For each tip, where the air was and how strong the trail is: x, y, z and strength.
var _points: Array[PackedVector4Array] = [PackedVector4Array(), PackedVector4Array()]
var _wait: float = 0.0
var _trail: ImmediateMesh = ImmediateMesh.new()
var _spot: ShaderMaterial = ShaderMaterial.new()

@onready var _plane: SmallPlane = get_parent()
@onready var _tyre_smoke: CPUParticles3D = _make_smoke(26, 1.1, Color(0.86, 0.86, 0.86, 0.55), 1.2, 2.6)
@onready var _engine_smoke: CPUParticles3D = _make_smoke(150, 3.5, Color(0.12, 0.12, 0.13, 0.85), 2.0, 5.5)
@onready var _spray: CPUParticles3D = _make_smoke(90, 1.6, Color(0.95, 0.98, 1.0, 0.8), 6.5, 2.6)


func _ready() -> void:
	var seen: MeshInstance3D = MeshInstance3D.new()
	seen.mesh = _trail
	seen.top_level = true
	seen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var air: StandardMaterial3D = StandardMaterial3D.new()
	air.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	air.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	air.vertex_color_use_as_albedo = true
	air.cull_mode = BaseMaterial3D.CULL_DISABLED
	seen.material_override = air
	seen.custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
	add_child(seen)
	_tyre_smoke.position = Vector3(0.0, -1.1, 0.5)
	_tyre_smoke.emission_box_extents = Vector3(1.2, 0.05, 0.2)
	_engine_smoke.one_shot = false
	_engine_smoke.position = Vector3(0.0, 0.2, -1.8)
	_engine_smoke.gravity = Vector3(0.0, 1.5, 0.0)
	_spray.gravity = Vector3(0.0, -7.0, 0.0)
	_spray.emission_box_extents = Vector3(2.5, 0.1, 2.5)
	_plane.touched_down.connect(_on_touched_down)
	_plane.broke.connect(_on_broke)


func _process(delta: float) -> void:
	if not _plane.is_broken:
		_engine_smoke.emitting = false
	var wanted: float = 0.0
	if not _plane.is_on_ground() and _plane.speed() > 25.0:
		wanted = maxf(smoothstep(trail_load, trail_load + 0.8, _plane.load_factor),
			0.7 * smoothstep(0.75, 1.0, _plane.stall_closeness()))
	_strength = move_toward(_strength, wanted, delta * 3.0)
	_wait -= delta
	var add: bool = _wait <= 0.0
	if add:
		_wait = 0.03
	_trail.clear_surfaces()
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	for i: int in tips.size():
		var line: PackedVector4Array = _points[i]
		for k: int in line.size():
			line[k].w -= delta / trail_time
		while not line.is_empty() and line[0].w <= 0.0:
			line.remove_at(0)
		var tip: Vector3 = _plane.to_global(tips[i])
		if add and _strength > 0.02:
			line.append(Vector4(tip.x, tip.y, tip.z, _strength))
		_points[i] = line
		if line.size() > 2:
			_draw_trail(line, camera.global_position)


func _draw_trail(line: PackedVector4Array, eye: Vector3) -> void:
	_trail.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for k: int in line.size():
		var here: Vector3 = Vector3(line[k].x, line[k].y, line[k].z)
		var other: int = k - 1 if k > 0 else 1
		var along: Vector3 = Vector3(line[other].x, line[other].y, line[other].z) - here
		var aside: Vector3 = along.cross(eye - here).normalized() * trail_width * (2.0 - line[k].w) * (1.0 if k > 0 else -1.0)
		_trail.surface_set_color(Color(1.0, 1.0, 1.0, 0.5 * line[k].w))
		_trail.surface_add_vertex(here + aside)
		_trail.surface_set_color(Color(1.0, 1.0, 1.0, 0.5 * line[k].w))
		_trail.surface_add_vertex(here - aside)
	_trail.surface_end()


func _make_smoke(amount: int, time: float, color: Color, speed: float, size: float) -> CPUParticles3D:
	_spot.shader = preload("res://game/plane/soft_spot.gdshader")
	var quad: QuadMesh = QuadMesh.new()
	quad.material = _spot
	var smoke: CPUParticles3D = CPUParticles3D.new()
	smoke.mesh = quad
	smoke.emitting = false
	smoke.one_shot = true
	smoke.explosiveness = 0.75 if time < 2.0 else 0.0
	smoke.amount = amount
	smoke.lifetime = time
	smoke.local_coords = false
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	smoke.emission_box_extents = Vector3.ONE * 0.2
	smoke.direction = Vector3.UP
	smoke.spread = 50.0
	smoke.initial_velocity_min = speed * 0.3
	smoke.initial_velocity_max = speed
	smoke.gravity = Vector3.ZERO
	smoke.scale_amount_min = size * 0.5
	smoke.scale_amount_max = size
	var grow: Curve = Curve.new()
	grow.add_point(Vector2(0.0, 0.25))
	grow.add_point(Vector2(1.0, 1.0))
	smoke.scale_amount_curve = grow
	var fade: Gradient = Gradient.new()
	fade.set_color(0, color)
	fade.set_color(1, Color(color, 0.0))
	smoke.color_ramp = fade
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(smoke)
	return smoke


func _on_touched_down(_sink: float) -> void:
	if _plane.linear_velocity.length() > 12.0:
		_tyre_smoke.restart()


func _on_broke(_reason: String) -> void:
	if _plane.is_in_the_sea:
		_spray.restart()
	else:
		_engine_smoke.restart()
