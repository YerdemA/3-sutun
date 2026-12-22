extends Resource

@export var walk_speed: float
@export var radians_per_pixel: float
@export var pitch_limit_degrees: float
@export var door_reach: float

@export_group("Seated")
@export var seated_yaw_limit_degrees: float
## Looking down past `lean_in_degrees` bends the head to the table.
@export var lean_in_degrees: float
@export var lean_out_degrees: float
@export var lean_fov: float
@export var lean_seconds: float
@export var sit_seconds: float
