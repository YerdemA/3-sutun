extends Resource

## How much of the body is felt while walking and standing.

@export_group("Head")
## How far the head sinks when a foot comes down, and sways to its side, in metres.
@export var sink: float = 0.022
@export var sway: float = 0.013
@export var settle_seconds: float = 0.35

@export_group("Breath")
## Seconds of walking until the breath is short, and of standing until it is calm.
@export var tire_seconds: float = 45.0
@export var rest_seconds: float = 14.0
## Seconds between two breaths, calm and out of breath.
@export var pause: Vector2 = Vector2(2.6, 0.75)
@export var loudness_db: Vector2 = Vector2(-38.0, -25.0)
