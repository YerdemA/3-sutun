extends InteractiveBody

## One paper on the board at the gate. Touching it is the choice.


func write(words: String, share: float) -> void:
	var size: Vector2 = get_parent().get_meta("paper_size")
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(size.x, size.y, 0.03)
	shape.shape = box
	add_child(shape)
	add_child(label(words, size.y * share, Color(0.13, 0.11, 0.15)))


static func label(words: String, height: float, ink: Color) -> Label3D:
	var text: Label3D = Label3D.new()
	text.text = words
	text.font_size = 72
	text.outline_size = 0
	text.pixel_size = height / text.font_size
	text.modulate = ink
	text.position.z = 0.008
	return text


## The wind takes it off the board.
func blow_away(seconds: float) -> void:
	process_mode = Node.PROCESS_MODE_DISABLED
	var paper: Node3D = get_parent()
	var away: Vector3 = Vector3(randf_range(3.0, 5.0), randf_range(0.4, 1.8), randf_range(0.6, 2.2))
	var fly: Tween = paper.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD)
	fly.set_ease(Tween.EASE_IN)
	fly.tween_property(paper, "position", paper.position + away, seconds)
	fly.tween_property(paper, "rotation", Vector3(randf_range(2, 5), randf_range(3, 6), 2), seconds)
	fly.chain().tween_callback(paper.hide)
