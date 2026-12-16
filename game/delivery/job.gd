class_name Job
extends Resource
## Something to take from one island to the other.

@export var what: String = "Medicine"
## Who's waiting, as it's shown when you take the job.
@export_multiline var why: String = ""
## Names of the places, as they're called in the world.
@export var from: String = "Crescent"
@export var to: String = "Summit"
## Time to get there once it's loaded, in minutes.
@export var minutes: float = 8.0
## How heavy it is, in kilograms. The plane feels it.
@export var weight: float = 40.0
## Breaks in a rough landing.
@export var fragile: bool = false
