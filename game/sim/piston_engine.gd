class_name PistonEngine
## A petrol engine without a turbo. It breathes the air around it, so it loses power with height and heat.

## Petrol in each kilogram of air for a perfect burn.
const PERFECT_MIX: float = 0.068

var rated_torque: float = 420.0
var rated_turns: float = 45.0
## In cubic metres.
var displacement: float = 0.00524
## Torque lost inside the engine, as a part of the rated torque.
var friction: float = 0.13
## Pressure in the intake with the throttle closed, as a part of the air outside.
var closed_throttle: float = 0.2
## How rich the mixture is with the lever all the way in, at sea level. 1 is a perfect burn.
var full_rich: float = 1.28

## The spark. Without it the engine only turns if the air turns it. With it, the starter helps when it's slow.
var ignition: bool = true
## In turns per second.
var turns: float = 11.0

## From the last step: torque in newton metres, fuel in kilograms per second, and the mixture.
var torque: float = 0.0
var fuel_flow: float = 0.0
var mix: float = 1.0
var intake_pressure: float = 0.0


static func from_data(data: Dictionary) -> PistonEngine:
	var made: PistonEngine = PistonEngine.new()
	made.rated_turns = data["rated_rpm"] / 60.0
	made.rated_torque = data["rated_power_kw"] * 1000.0 / (TAU * made.rated_turns)
	made.displacement = data["displacement_litres"] * 0.001
	made.friction = data["friction"]
	made.closed_throttle = data["closed_throttle"]
	made.full_rich = data["full_rich"]
	return made


## `mixture` is the lever from 0 (cut) to 1 (rich). Below 0 it's set for you.
func update(throttle: float, mixture: float, pressure: float, temperature: float, has_fuel: bool) -> void:
	var speed: float = turns / rated_turns
	# A closed throttle chokes the engine more the faster it turns.
	var open: float = closed_throttle + (0.97 - closed_throttle) * pow(throttle, 0.8)
	open *= 1.0 - 0.25 * (1.0 - throttle) * clampf(speed, 0.0, 1.5)
	intake_pressure = pressure * open
	var air: float = intake_pressure / Atmosphere.SEA_LEVEL_PRESSURE * sqrt(Atmosphere.SEA_LEVEL_TEMPERATURE / temperature)
	var density_part: float = pressure / Atmosphere.SEA_LEVEL_PRESSURE * Atmosphere.SEA_LEVEL_TEMPERATURE / temperature
	# The carburettor measures how much air goes by, not how much it weighs, so it gets richer as you climb.
	mix = full_rich * mixture / sqrt(density_part)
	if mixture < 0.0:
		mix = 1.15 if throttle > 0.8 else 1.05
	var burns: bool = ignition and has_fuel and turns > 5.0 and mix > 0.55 and mix < 1.9
	var burn: float = 0.0
	if burns:
		burn = 1.0 - (0.9 if mix > 1.12 else 2.6) * pow(mix - 1.12, 2.0)
	var loss: float = friction * (0.75 + 0.25 * speed * speed) if turns > 0.2 else 0.0
	torque = rated_torque * ((1.0 + friction) / 0.97 * air * maxf(burn, 0.0) - loss)
	if ignition and has_fuel and turns < 6.0:
		torque += rated_torque * 0.9
	var breathed: float = 1.225 * air * displacement * turns * 0.5 * 0.82
	fuel_flow = breathed * PERFECT_MIX * mix if ignition and has_fuel and turns > 2.0 else 0.0


func is_running() -> bool:
	return ignition and torque > -rated_torque * friction * 0.7 and turns > 5.0


func rpm() -> float:
	return turns * 60.0


func power() -> float:
	return torque * TAU * turns
