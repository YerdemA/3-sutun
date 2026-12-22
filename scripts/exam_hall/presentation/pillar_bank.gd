extends StaticBody3D

signal collapse_finished(index: int)

const FALL: PackedScene = preload("res://scenes/exam_hall/pillar_fall.tscn")


func collapse(index: int, already_fallen: bool = false) -> void:
	var pillar: Node3D = get_node_or_null("Pillar%d" % index)
	if not pillar or not pillar.visible:
		return
	var debris: Node3D = FALL.instantiate()
	debris.transform = pillar.transform
	debris.name = "Debris%d" % index
	pillar.hide()
	add_child(debris)
	var collider: CollisionShape3D = get_node("Pillar%dCollision" % index)
	var stump: BoxShape3D = collider.shape.duplicate()
	var height: float = pillar.scale.y * .708
	collider.position.y = pillar.position.y + height * .5
	stump.size.y = height
	collider.shape = stump
	if already_fallen:
		debris.restore()
		return
	debris.settled.connect(collapse_finished.emit.bind(index), CONNECT_ONE_SHOT)
	debris.play()
