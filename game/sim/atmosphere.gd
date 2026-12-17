class_name Atmosphere
## The air at each height: the International Standard Atmosphere up to 11 km.

const SEA_LEVEL_TEMPERATURE: float = 288.15
const SEA_LEVEL_PRESSURE: float = 101325.0
const SEA_LEVEL_DENSITY: float = 1.225
const LAPSE: float = 0.0065
const GAS: float = 287.053
const GRAVITY: float = 9.80665

## How much warmer than the standard day it is, in degrees.
var warmer: float = 0.0
## Pressure at sea level, in pascals. Altimeters are set to it.
var sea_pressure: float = SEA_LEVEL_PRESSURE


## In kelvin. `height` is in metres above the sea.
func temperature(height: float) -> float:
	return SEA_LEVEL_TEMPERATURE + warmer - LAPSE * clampf(height, -500.0, 11000.0)


## In pascals.
func pressure(height: float) -> float:
	var standard: float = SEA_LEVEL_TEMPERATURE - LAPSE * clampf(height, -500.0, 11000.0)
	return sea_pressure * pow(standard / SEA_LEVEL_TEMPERATURE, GRAVITY / (GAS * LAPSE))


## In kilograms per cubic metre.
func density(height: float) -> float:
	return pressure(height) / (GAS * temperature(height))


## What the airspeed dial shows, from the true speed, in the same unit.
func indicated(true_speed: float, height: float) -> float:
	return true_speed * sqrt(density(height) / SEA_LEVEL_DENSITY)
