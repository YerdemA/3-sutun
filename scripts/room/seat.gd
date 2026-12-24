class_name Seat
extends InteractiveBody

## A chair the player sits on by using it. Walking keys stand up again.

@export var eyes: Marker3D
## Where the head goes when the player looks down at the table. Optional.
@export var lean: Marker3D
@export var exit: Marker3D
## Nobody gets up from here for now.
@export var holds: bool = false


func interact(actor: CharacterBody3D) -> void:
	actor.call("sit", self)
	super(actor)


func set_taken(taken: bool) -> void:
	for shape: Node in find_children("*", "CollisionShape3D", false, false):
		shape.set_deferred("disabled", taken)
