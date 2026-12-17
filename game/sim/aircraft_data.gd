class_name AircraftData
## Reads the file that describes a plane. Files are plain JSON: they can't run code, so they're safe to share.

const NEEDED: Dictionary[String, Array] = {
	"": ["name", "mass", "airfoils", "surfaces", "bodies", "body_volume", "engine", "propeller", "gear", "tabs", "speeds_kt", "approach"],
	"mass": ["empty_kg", "empty_place", "empty_inertia", "heaviest_kg", "stations", "tanks"],
	"tabs": ["aileron", "rudder"],
	"approach": ["knots", "path_deg", "flaps", "throttle", "trim", "angle_deg", "rpm"],
	"engine": ["rated_power_kw", "rated_rpm", "displacement_litres", "friction", "closed_throttle", "full_rich"],
	"propeller": ["diameter", "place", "inertia", "table"],
}
const NEEDED_IN_LISTS: Dictionary[String, Array] = {
	"surfaces": ["name", "airfoil", "mirror", "vertical", "strips", "root", "span", "root_chord", "tip_chord",
		"taper_from", "sweep_deg", "dihedral_deg", "incidence_deg", "washout_deg", "controls"],
	"bodies": ["place", "drag_area"],
	"gear": ["name", "place", "radius", "spring", "damping", "brake", "steers"],
}


## The data of a plane, or an empty dictionary if something's wrong. The reason goes to the log.
static func read(path: String) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(path)
	var reader: JSON = JSON.new()
	if text.is_empty() or reader.parse(text) != OK:
		push_error("%s: line %d: %s" % [path, reader.get_error_line(), reader.get_error_message()])
		return {}
	if not reader.data is Dictionary:
		push_error("%s: it has to start with {" % path)
		return {}
	var data: Dictionary = reader.data
	var wrong: PackedStringArray = problems(data)
	for problem: String in wrong:
		push_error("%s: %s" % [path, problem])
	return data if wrong.is_empty() else {}


## Everything that's missing or makes no sense, in words that help to fix it.
static func problems(data: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for part: String in NEEDED:
		var inside: Variant = data if part == "" else data.get(part)
		if not inside is Dictionary:
			continue
		for key: String in NEEDED[part]:
			if not (inside as Dictionary).has(key):
				found.append("\"%s\" is missing%s" % [key, "" if part == "" else " in \"%s\"" % part])
	for part: String in NEEDED_IN_LISTS:
		for item: Variant in data.get(part, []):
			for key: String in NEEDED_IN_LISTS[part]:
				if not (item is Dictionary and (item as Dictionary).has(key)):
					found.append("\"%s\" is missing in one of the \"%s\"" % [key, part])
	if not found.is_empty():
		return found
	for surface: Dictionary in data["surfaces"]:
		if not (data["airfoils"] as Dictionary).has(surface["airfoil"]):
			found.append("the %s uses the airfoil \"%s\", which isn't in \"airfoils\"" % [surface["name"], surface["airfoil"]])
		if surface["strips"] < 1 or surface["strips"] > 20:
			found.append("the %s needs between 1 and 20 strips" % surface["name"])
	if data["mass"]["empty_kg"] <= 0.0:
		found.append("\"empty_kg\" has to be more than 0")
	return found
