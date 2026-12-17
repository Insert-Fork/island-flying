# Add or change a plane

A plane is a folder here with an `aircraft.json`. The game works out how it flies from that file: you describe the plane, and you don't write any code.

1. Copy `trainer/` and give it another name.
2. Change its numbers.
3. See what it can do:

```
godot --headless --path . -s res://tests/flight_report.gd -- res://game/aircraft/your_plane/aircraft.json
```

4. Compare the report with the handbook of a real plane like yours, and say which one in the pull request.

If something's missing in the file, the message says what.

## Directions and units

Places are `[x, y, z]` in metres from the middle of the plane: **x to the right, y up and z to the back**. So the nose has a negative z. Weights are in kilograms, and names that end in `_deg` are in degrees.

## What each part is

| Part | What it says |
| --- | --- |
| `mass` | Empty weight and its balance, the seats, the cargo and the tanks |
| `airfoils` | Lift and drag of each wing section, from wind tunnel data. Say where it comes from in `source` |
| `surfaces` | Wing, tail and fin: where they are, their size and their controls. `root` is at a quarter of the chord |
| `bodies` | Parts that only make drag: `drag_area` is `[from the side, from above, from the front]` in square metres |
| `body_volume` | Volume of the fuselage in cubic metres. It makes the plane less steady, as in real ones |
| `engine` | Power, size and losses of a petrol engine without a turbo |
| `propeller` | Thrust and power for each `J`: the distance it moves in one turn, divided by its diameter |
| `gear` | The wheels: springs, brakes and which one steers |
| `tabs` | Small fixed corrections to fly straight at cruise. The report tells you which ones to use |
| `speeds_kt` | Speeds that pilots need to know, in knots |
| `approach` | How it comes down to a runway, for starting there with L. Choose `knots`, `path_deg` and `flaps`, and the report gives you the rest |

## Which numbers to trust

Measure the shape and the weight, and take the airfoils from a report. Then change only `drag_area` until the top speed is right. If the stall or the climb are still far off, there's a mistake in the shape or the weight: don't hide it by changing the airfoil.

## What it doesn't do yet

Jets, turbos, propellers that change their pitch, more than one engine, and speeds close to the speed of sound.
