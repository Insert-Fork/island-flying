extends SceneTree
## Prints what a plane can do, to compare it with real ones or after changing its file:
## godot --headless --path . -s res://tests/flight_report.gd -- res://game/aircraft/trainer/aircraft.json


func _initialize() -> void:
	var paths: PackedStringArray = OS.get_cmdline_user_args()
	var path: String = paths[0] if not paths.is_empty() else "res://game/aircraft/trainer/aircraft.json"
	var model: FlightModel = FlightModel.new(AircraftData.read(path))
	_fill(model)
	var lab: FlightLab = FlightLab.new(model)
	var knot: float = FlightLab.KNOT
	print("%s at %.0f kg, balance at %.2f m, wing %.1f m2" % [model.data["name"], model.mass, model.centre.z, model.surfaces.area("wing")])
	print("Stall: %.1f kt, with flaps %.1f kt" % [lab.stall_speed(0.0) / knot, lab.stall_speed(1.0) / knot])
	var climb: Vector2 = lab.best_climb()
	print("Best climb: %.0f ft/min at %.0f kt" % [climb.y / FlightLab.FEET_PER_MINUTE, climb.x / knot])
	var glide: Vector2 = lab.best_glide()
	print("Best glide: %.1f to 1 at %.0f kt" % [glide.y, glide.x / knot])
	lab.balance(glide.x, 0.0, 0.0)
	print("Gliding, the propeller turns at %.0f rpm and pulls %.0f N" % [model.engine.rpm(), model.propeller.thrust])
	model.throttle = 0.0
	lab.settle(0.6, 0.0, 0.0)
	print("On the ground it idles at %.0f rpm" % model.engine.rpm())
	model.throttle = 1.0
	lab.settle(0.6, 0.0, 0.0)
	print("On the ground with full throttle: %.0f rpm and %.0f N" % [model.engine.rpm(), model.propeller.thrust])
	var fastest: float = lab.level_speed(1.0)
	print("Fastest level flight: %.0f kt at %.0f rpm, %.0f%% power" % [fastest / knot, model.engine.rpm(), lab.power_part() * 100.0])
	lab.height = 2438.0
	for throttle: float in [0.5, 0.6, 0.7, 0.8, 1.0]:
		var speed: float = lab.level_speed(throttle)
		print("8000 ft, throttle %.0f%%: %.0f kt at %.0f rpm, %.0f%% power, %.1f l/h" % [throttle * 100.0, speed / knot,
			model.engine.rpm(), lab.power_part() * 100.0, model.engine.fuel_flow * 3600.0 / 0.72])
	lab.height = 0.0
	print("Steadiness: %.0f%% of the chord" % (lab.steadiness(90.0 * knot) * 100.0))
	var sideways: Vector2 = lab.sideways(90.0 * knot)
	print("In slanted air: yaw %.3f, roll %.3f" % [sideways.x, sideways.y])
	print("Roll at 90 kt: %.0f degrees per second" % rad_to_deg(lab.roll_rate(90.0 * knot)))
	var tabs: Vector2 = lab.tabs(100.0 * knot, 0.72)
	print("Tabs to fly straight at 100 kt: aileron %.4f, rudder %.4f" % [tabs.x, tabs.y])
	_print_approach(AircraftData.read(path))
	quit()


## Numbers for the "approach" part of the file, with the plane loaded as it starts in the game.
func _print_approach(data: Dictionary) -> void:
	var model: FlightModel = FlightModel.new(data)
	var lab: FlightLab = FlightLab.new(model)
	var approach: Dictionary = data["approach"]
	var throttle: float = lab.throttle_for(float(approach["knots"]) * FlightLab.KNOT,
		-deg_to_rad(approach["path_deg"]), approach["flaps"])
	print("Approach at %.0f kt, %.0f degrees down and flaps %.0f%%: throttle %.3f, trim %.3f, angle_deg %.2f, rpm %.0f" % [
		approach["knots"], approach["path_deg"], float(approach["flaps"]) * 100.0, throttle, lab.stick,
		rad_to_deg(lab.angle), model.engine.rpm()])


## The heaviest it can be, which is how real planes are measured.
func _fill(model: FlightModel) -> void:
	for tank: Dictionary in model.data["mass"]["tanks"]:
		model.fuel[tank["name"]] = tank["holds_kg"]
	model.loads["front passenger"] = 80.0
	model.weigh()
	model.loads["back seat"] = maxf(float(model.data["mass"]["heaviest_kg"]) - model.mass, 0.0)
	model.weigh()
