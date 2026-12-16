class_name LiftingSurfaces
## The wing, the tail and the fin, cut into strips.
##
## Each strip leaves a horseshoe vortex behind, and every vortex bends the air at every other strip
## (Prandtl's lifting line, with all the surfaces together). The drag of making lift, the way the wing
## bends the air at the tail, and the damping of every turn come out of it. Nobody writes them by hand.

## The fastest that vortices follow the lift, for each step of 1/120 s.
const FOLLOW: float = 0.28

class Strip:
	var place: Vector3
	var forward: Vector3
	var normal: Vector3
	var width: float
	var chord: float
	var airfoil: Airfoil
	var surface: String
	## -1 on the left and 1 on the right.
	var side: float
	var controls: Array[Dictionary] = []
	## Part of the strip that's inside the wake of the propeller.
	var in_wake: float = 0.0
	# What happened in the last step.
	var attached: float = 1.0
	var vortex: float = 0.0
	## Narrow strips bend their own air a lot, so they have to follow more slowly or they'd never settle.
	var follow: float = FOLLOW
	var angle: float = 0.0
	var lift: float = 0.0

var strips: Array[Strip] = []
## Force and turning force from the last step, around the origin, in newtons and newton metres.
var force: Vector3 = Vector3.ZERO
var torque: Vector3 = Vector3.ZERO
## Half the span of the widest surface, in metres.
var half_span: float = 1.0

## Air moved at strip i by a vortex of strength 1 at strip j, at i * count + j.
var _bends: PackedVector3Array = PackedVector3Array()
var _vortices: PackedFloat32Array = PackedFloat32Array()


static func from_data(surfaces: Array, airfoils: Dictionary) -> LiftingSurfaces:
	var made: LiftingSurfaces = LiftingSurfaces.new()
	for data: Dictionary in surfaces:
		for side: float in ([-1.0, 1.0] if data["mirror"] else [1.0]):
			made._add_surface(data, side, Airfoil.from_data(airfoils[data["airfoil"]]))
	made._find_bends()
	return made


## Marks the strips that the propeller blows on.
func set_wake(propeller: Vector3, radius: float) -> void:
	for strip: Strip in strips:
		strip.in_wake = 0.0
		if strip.place.z < propeller.z:
			continue
		var along: Vector3 = strip.normal.cross(strip.forward)
		for i: int in 8:
			var spot: Vector3 = strip.place + along * strip.width * ((i + 0.5) / 8.0 - 0.5)
			if Vector2(spot.x - propeller.x, spot.y - propeller.y).length() < radius * 0.9:
				strip.in_wake += 0.125


## Works out the forces. `velocity` and `turning` are how the plane moves through the air, in its own
## directions. `inputs` has each control from -1 to 1. `ground_part` is 1 high up and goes to 0 on the ground.
func update(velocity: Vector3, turning: Vector3, density: float, inputs: Dictionary, blown: float,
		swirl: float, axis: Vector3, ground_part: float, delta: float) -> void:
	force = Vector3.ZERO
	torque = Vector3.ZERO
	var count: int = strips.size()
	for i: int in count:
		var strip: Strip = strips[i]
		var moving: Vector3 = velocity + turning.cross(strip.place)
		if strip.in_wake > 0.0:
			moving.z -= blown * strip.in_wake
			var out: Vector2 = Vector2(strip.place.x - axis.x, strip.place.y - axis.y)
			var far: float = maxf(out.length(), 0.25)
			moving -= Vector3(out.y, -out.x, 0.0) / far * swirl * strip.in_wake
		var bent: Vector3 = Vector3.ZERO
		var row: int = i * count
		for j: int in count:
			bent += _bends[row + j] * _vortices[j]
		moving -= bent * ground_part

		var ahead: float = moving.dot(strip.forward)
		var up: float = moving.dot(strip.normal)
		var fast: float = sqrt(ahead * ahead + up * up)
		if fast < 0.5:
			strip.vortex = 0.0
			strip.lift = 0.0
			strip.angle = 0.0
			continue
		var angle: float = atan2(-up, ahead)
		var flap: float = 0.0
		var flap_drag: float = 0.0
		for control: Dictionary in strip.controls:
			var turned: float = _control_angle(control, strip.side, inputs)
			flap += turned * control["power"] * (1.0 - 0.35 * minf(absf(turned) / 0.7, 1.0))
			flap_drag += control["drag"] * sin(turned) * sin(turned) * control["part"]

		# The air needs the time to cross a few chords to let go or to come back.
		var foil: Airfoil = strip.airfoil
		var goal: float = foil.settled(angle, -0.15 * maxf(flap, 0.0))
		strip.attached = lerpf(goal, strip.attached, exp(-delta * fast / (4.0 * strip.chord)))
		var lift: float = foil.lift(angle, flap, strip.attached)
		var drag: float = foil.drag(angle, lift, strip.attached, flap_drag)
		var moment: float = foil.moment(angle, flap, strip.attached)
		strip.angle = angle
		strip.lift = lift
		strip.vortex = lerpf(strip.vortex, 0.5 * fast * strip.chord * lift, strip.follow)

		var press: float = 0.5 * density * fast * fast * strip.width * strip.chord
		var flow: Vector3 = (strip.forward * ahead + strip.normal * up) / fast
		var lifted: Vector3 = (strip.normal * ahead - strip.forward * up) / fast
		var push: Vector3 = (lifted * lift - flow * drag) * press
		force += push
		torque += strip.place.cross(push) + strip.forward.cross(strip.normal) * moment * press * strip.chord
	for i: int in count:
		_vortices[i] = strips[i].vortex


## The most that any strip of the wing has let go, from 0 to 1.
func stalled(surface: String) -> float:
	var total: float = 0.0
	var area: float = 0.0
	for strip: Strip in strips:
		if strip.surface == surface:
			total += (1.0 - strip.attached) * strip.width * strip.chord
			area += strip.width * strip.chord
	return total / maxf(area, 0.001)


## How close the wing is to its stall angle. 1 is the stall.
func closeness(surface: String) -> float:
	var most: float = 0.0
	for strip: Strip in strips:
		if strip.surface == surface:
			most = maxf(most, strip.angle / strip.airfoil.stall)
	return most


func area(surface: String) -> float:
	var total: float = 0.0
	for strip: Strip in strips:
		if strip.surface == surface:
			total += strip.width * strip.chord
	return total


## Starts from still air.
func reset() -> void:
	_vortices.fill(0.0)
	for strip: Strip in strips:
		strip.vortex = 0.0
		strip.attached = 1.0


func _control_angle(control: Dictionary, side: float, inputs: Dictionary) -> float:
	var input: float = inputs.get(control["input"], 0.0)
	if control["input"] == "aileron":
		input *= -side
	return input * (control["down"] if input > 0.0 else control["up"])


func _add_surface(data: Dictionary, side: float, foil: Airfoil) -> void:
	var count: int = int(data["strips"])
	var span: float = data["span"]
	var root: Vector3 = Vector3(data["root"][0] * side, data["root"][1], data["root"][2])
	var is_fin: bool = data["vertical"]
	var rise: float = deg_to_rad(data["dihedral_deg"])
	var out: Vector3 = Vector3.UP if is_fin else Vector3(side * cos(rise), sin(rise), 0.0)
	half_span = maxf(half_span, span) if not is_fin else half_span
	for i: int in count:
		# Narrower strips near the tip, where the lift changes fastest.
		var from: float = lerpf(float(i) / count, sin(0.5 * PI * i / count), 0.6)
		var to: float = lerpf(float(i + 1) / count, sin(0.5 * PI * (i + 1) / count), 0.6)
		var middle: float = 0.5 * (from + to)
		var strip: Strip = Strip.new()
		strip.surface = data["name"]
		strip.side = side
		strip.airfoil = foil
		strip.width = (to - from) * span
		var taper: float = clampf((middle - data["taper_from"]) / (1.0 - data["taper_from"]), 0.0, 1.0)
		strip.chord = lerpf(data["root_chord"], data["tip_chord"], taper)
		strip.place = root + out * middle * span + Vector3.BACK * tan(deg_to_rad(data["sweep_deg"])) * middle * span
		var set_at: float = deg_to_rad(data["incidence_deg"] - data["washout_deg"] * middle)
		var side_normal: Vector3 = Vector3.RIGHT if is_fin else Vector3(-sin(rise) * side, cos(rise), 0.0)
		strip.forward = (Vector3.FORWARD * cos(set_at) + side_normal * sin(set_at)).normalized()
		strip.normal = (side_normal * cos(set_at) - Vector3.FORWARD * sin(set_at)).normalized()
		for control: Dictionary in data["controls"]:
			var covered: float = (minf(to, control["to"]) - maxf(from, control["from"])) / (to - from)
			if covered > 0.0:
				strip.controls.append(_make_control(control, minf(covered, 1.0)))
		strips.append(strip)


## Thin airfoil theory says how much a flap of this size turns the whole section.
func _make_control(data: Dictionary, covered: float) -> Dictionary:
	var hinge: float = acos(2.0 * data["chord"] - 1.0)
	return {
		"input": data["input"],
		"power": (1.0 - (hinge - sin(hinge)) / PI) * covered,
		"drag": 1.7 * pow(data["chord"], 1.38) * 1.3,
		"part": covered,
		"up": deg_to_rad(data["up_deg"]),
		"down": deg_to_rad(data["down_deg"]),
	}


func _find_bends() -> void:
	var count: int = strips.size()
	_bends.resize(count * count)
	_vortices.resize(count)
	_vortices.fill(0.0)
	for j: int in count:
		var from: Strip = strips[j]
		var along: Vector3 = from.normal.cross(from.forward)
		var one: Vector3 = from.place - along * from.width * 0.5
		var two: Vector3 = from.place + along * from.width * 0.5
		# Lift pushes the air the other way between the two trails.
		var turn: float = -signf((_trail(one, from.place, 0.02) - _trail(two, from.place, 0.02)).dot(from.normal))
		for i: int in count:
			var at: Strip = strips[i]
			var same: bool = at.surface == from.surface
			var core: float = 0.02 if same else 0.25
			var moved: Vector3 = _trail(one, at.place, core) - _trail(two, at.place, core)
			if not same:
				moved += _line(two, one, at.place, core)
			_bends[i * count + j] = moved * turn
		var own: float = 0.5 * from.chord * from.airfoil.lift_slope * absf(_bends[j * count + j].dot(from.normal))
		from.follow = minf(FOLLOW, 0.7 / (1.0 + own))


## Air moved at a place by a straight trail that starts at a point and goes back for ever.
func _trail(start: Vector3, place: Vector3, core: float) -> Vector3:
	var to: Vector3 = place - start
	var aside: Vector3 = Vector3(to.x, to.y, 0.0)
	var far: float = aside.length_squared() + core * core
	return Vector3.BACK.cross(aside) / far * (1.0 + to.z / sqrt(to.length_squared() + core * core)) / (4.0 * PI)


func _line(one: Vector3, two: Vector3, place: Vector3, core: float) -> Vector3:
	var a: Vector3 = place - one
	var b: Vector3 = place - two
	var crossed: Vector3 = a.cross(b)
	var length: Vector3 = two - one
	var far: float = crossed.length_squared() + core * core * length.length_squared()
	return crossed / far * length.dot(a.normalized() - b.normalized()) / (4.0 * PI)
