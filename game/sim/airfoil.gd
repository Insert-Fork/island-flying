class_name Airfoil
## Lift, drag and twist of a wing section at any angle, stalls included.
##
## The stall follows Kirchhoff's model: the air lets go of the wing little by little from the back,
## and `attached` says how much still follows it, from 1 to 0.

## Lift for each radian.
var lift_slope: float = 6.0
## Angle without lift, in radians.
var zero_lift: float = 0.0
## Angle where half of the air has let go, going up and going down, in radians.
var stall: float = 0.28
var stall_down: float = -0.24
## How sudden the stall is, in radians. Smaller is more sudden.
var stall_softness: float = 0.03
var base_drag: float = 0.0065
## Drag that grows with the square of the lift.
var lift_drag: float = 0.006
## Twist around the quarter chord. Negative puts the nose down.
var twist: float = 0.0


static func from_data(data: Dictionary) -> Airfoil:
	var made: Airfoil = Airfoil.new()
	made.lift_slope = data["lift_slope_per_deg"] * 180.0 / PI
	made.zero_lift = deg_to_rad(data["zero_lift_deg"])
	made.stall = deg_to_rad(data["stall_deg"])
	made.stall_down = deg_to_rad(data["stall_down_deg"])
	made.stall_softness = deg_to_rad(data["stall_softness_deg"])
	made.base_drag = data["base_drag"]
	made.lift_drag = data["lift_drag"]
	made.twist = data["twist"]
	return made


## How much of the air follows the section once it has settled. `flap_shift` is the stall moved by a flap.
func settled(angle: float, flap_shift: float) -> float:
	var past: float = maxf(angle - stall - flap_shift, stall_down - angle)
	return 1.0 / (1.0 + exp(clampf(past / stall_softness, -30.0, 30.0)))


## Lift coefficient. `flap` is the angle that a flap or a control adds, in radians.
func lift(angle: float, flap: float, attached: float) -> float:
	var part: float = 0.5 * (1.0 + sqrt(attached))
	var flying: float = lift_slope * sin(angle - zero_lift + flap) * part * part
	# Once it has let go it's a flat plate.
	var plate: float = 1.1 * sin(2.0 * angle)
	return lerpf(plate, flying, smoothstep(0.0, 0.25, attached))


func drag(angle: float, lift_now: float, attached: float, flap_drag: float) -> float:
	return (base_drag + lift_drag * lift_now * lift_now * attached + flap_drag
		+ (1.0 - attached) * 1.8 * sin(angle) * sin(angle))


func moment(angle: float, flap: float, attached: float) -> float:
	return (twist - 0.65 * flap) * attached - (1.0 - attached) * 0.40 * sin(angle)
