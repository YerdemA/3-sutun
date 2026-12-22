extends Node3D

signal settled

@export var fracture_delay: float = .095
@export var fall_time: float = 1.15
@export var settle_time: float = .23


func play() -> void:
	var fall: Tween = create_tween().set_parallel()
	var pieces: Array[Node] = find_children("Piece*", "Node3D", false)
	for i: int in pieces.size():
		var piece: Node3D = pieces[i]
		var landing: Marker3D = get_node("Landing%d" % i)
		var end: Vector3 = landing.position
		var delay: float = i * fracture_delay
		var duration: float = fall_time * sqrt((i + 1.0) / pieces.size())
		var bounce: float = .08 + .02 * i
		(
			fall
			. tween_property(piece, "position:y", end.y, duration)
			. set_delay(delay)
			. set_trans(Tween.TRANS_QUAD)
			. set_ease(Tween.EASE_IN)
		)
		(
			fall
			. tween_property(piece, "position:y", end.y + bounce, settle_time * .35)
			. set_delay(delay + duration)
			. set_trans(Tween.TRANS_QUAD)
			. set_ease(Tween.EASE_OUT)
		)
		(
			fall
			. tween_property(piece, "position:y", end.y, settle_time * .65)
			. set_delay(delay + duration + settle_time * .35)
			. set_trans(Tween.TRANS_QUAD)
			. set_ease(Tween.EASE_IN)
		)
		for axis: String in ["x", "z"]:
			(
				fall
				. tween_property(piece, "position:" + axis, end[axis], duration + settle_time)
				. set_delay(delay)
				. set_trans(Tween.TRANS_SINE)
			)
		(
			fall
			. tween_property(piece, "rotation", landing.rotation, duration)
			. set_delay(delay)
			. set_trans(Tween.TRANS_QUAD)
			. set_ease(Tween.EASE_IN)
		)
	fall.chain().tween_callback(settled.emit)


func restore() -> void:
	var pieces: Array[Node] = find_children("Piece*", "Node3D", false)
	for i: int in pieces.size():
		var piece: Node3D = pieces[i]
		var landing: Marker3D = get_node("Landing%d" % i)
		piece.position = landing.position
		piece.rotation = landing.rotation
