# Roadmap

Each step makes the simulator more real than everything after it would, so we go in order. Inside a step, people can work at the same time.

| Step | What you get | State |
| --- | --- | --- |
| **0. A game that works** | One plane, two islands, landings, wind and deliveries | Done |
| **1. It flies like a real one** | Physics from the shape of the plane, with published numbers as tests | Started |
| **2. You operate it like a real one** | Engine, fuel, electricity, radios and checklists | Next |
| **3. Real weather** | Turbulence, clouds, rain, pressure and visibility | |
| **4. A big world** | Ground that loads while you fly, with no loss of precision far from the start | |
| **5. The real Earth** | Heights, coasts and airports from open data | |
| **6. The community adds to it** | Planes, places and missions that you install from a folder | Grows with every step |

## Step 1 in detail

Done:

- Standard atmosphere
- Wing, tail and fin in strips, with stalls, downwash, propeller wash and ground effect
- Piston engine and fixed-pitch propeller
- Fuel, weight and balance
- Torque, slipstream, blade effect and gyroscopic forces
- A report and tests that compare the plane with published numbers

Still to do, the most useful first:

1. **Turbulence that follows a real model** (Dryden), with gusts that push each wing differently.
2. **Take-off and landing distances** checked against a handbook, on tarmac and on grass.
3. **How it moves after you let go**: compare its oscillations with an independent simulator.
4. **Spins** that start and stop like the ones in a handbook.
5. **Damage**: flaps that break when you go too fast, and a propeller that hits the ground.
6. **A second plane**, quite different from the first. It proves that a file is enough.

## Why made-up islands first

The real Earth needs three things that we don't have yet: ground that loads in pieces, a way to keep precision thousands of kilometres from the start, and gigabytes of data. None of them makes the plane fly better. Physics, systems and weather work the same in both worlds, so nothing we do now is lost.
