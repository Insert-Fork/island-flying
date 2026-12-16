# Island flying: what we're making

A real flight simulator that's free, open source and made by its community. It starts with one small plane and two made-up islands, and it's built so that anyone can add planes, places and instruments.

## What comes first

When two things compete, the one higher on this list wins.

1. **The plane flies like a real one.** Forces come from its shape, its weight, its engine and the air. We don't script how it should feel. Its numbers match published data of real planes, and a test says so.
2. **You operate it like a real one.** Trim, mixture, fuel, weight and balance, radios and checklists, because they change the flight.
3. **The weather is real.** Wind, turbulence, clouds and pressure follow the physics of the air, and they decide whether to go.
4. **There's a world to fly over.** Big enough for real trips, with airports you can find by navigating.
5. **It looks and sounds good.** Beauty matters, but never at the cost of the first four.

## How it should feel

- **Honest.** If you do what a real pilot does, it works. If you don't, the plane shows you why.
- **Quiet, then busy.** Time to look out of the window, followed by a landing that needs both hands.
- **Open to everybody.** A person with a keyboard can fly on the first day. Help is optional, and it moves the controls: it never changes the physics.
- **Useful.** Flights have a reason: somebody is waiting for what you carry.

## How we build it

- **Planes, places and missions are files, not code.** The game reads them, so people can share them without changing the game. They can't run code, so they're safe to open.
- **Everything in the physics can be tested without opening the game.** An agent has to be able to change something, run the tests and know if it got better or worse.
- **Every number has a source**: a handbook, a report, a measurement or a calculation that others can repeat.
- **Real units inside**: metres, kilograms, seconds and newtons. Pilots see knots, feet and the units of real cockpits.

## The world

The islands are made up for now. Physics, systems and weather don't depend on the map, and a small world is quick to load and test. The step after that is the real Earth, from open data, and we choose everything today so that it's possible: real units, real atmosphere and no limits tied to these two islands.

## What it isn't

- An arcade game with the look of a simulator.
- A combat game.
- A place for real brands, logos or paint schemes without permission. A plane can behave like a real type and still be our own design.
- A copy of another simulator. We don't use its code, its art or its data.

## Decided

- A landing that's too hard ends the flight. Breaking only one part comes when we model damage.
- Pilot help is on at the start, and one key turns it off.

This page settles arguments. To change it, open an issue and explain what the simulator would gain. The order of the work is in [ROADMAP.md](ROADMAP.md).
