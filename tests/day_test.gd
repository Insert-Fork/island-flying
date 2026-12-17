extends GdUnitTestSuite
## Checks the time of day.

var _world: Node3D
var _day: Day


func before_test() -> void:
	_world = auto_free(load("res://game/world/world.tscn").instantiate())
	add_child(_world)
	_day = _world.get_node("Day")


func test_the_sun_is_up_by_day_and_down_at_night() -> void:
	_day.hour = 13.0
	assert_float(_day.sun_height()).is_greater(50.0)
	_day.hour = 23.0
	assert_float(_day.sun_height()).is_less(-10.0)
	_day.hour = 3.0
	assert_float(_day.sun_height()).is_less(-10.0)


func test_going_forward_reaches_every_part_of_the_day() -> void:
	var seen: Array[float] = []
	for i: int in _day.stops.size():
		_day.go_forward()
		for k: int in 4000:
			_day._process(0.05)
			if _day._goal < 0.0:
				break
		seen.append(snappedf(_day.hour, 0.1))
	assert_array(seen).contains_exactly_in_any_order([6.9, 12.0, 19.3, 22.5])


func test_lights_come_on_at_night() -> void:
	_day.hour = 23.0
	_day._apply()
	assert_float(_day.darkness).is_equal(1.0)
	assert_bool((_world.get_node("Crescent/Lighthouse").get("_lamp") as Light3D).visible).is_true()
	_day.hour = 12.0
	_day._apply()
	assert_bool((_world.get_node("Crescent/Lighthouse").get("_lamp") as Light3D).visible).is_false()
