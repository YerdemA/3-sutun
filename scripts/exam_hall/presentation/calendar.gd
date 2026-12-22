extends Node3D

@export var slow_interval: float = 5.0
@export var fast_interval: float = .65
@export var fall_seconds: float = 1.6


func set_pressure(pressure: float) -> void:
	$Timer.start(lerpf(slow_interval, fast_interval, pressure))


func stop() -> void:
	$Timer.stop()


func _drop() -> void:
	var page: Node3D = $Page.duplicate()
	add_child(page)
	var drift: float = .18 * sin(Time.get_ticks_msec() * .002)
	var motion: Tween = create_tween().set_parallel()
	motion.tween_property(page, "position:z", .56, fall_seconds).set_trans(Tween.TRANS_SINE)
	motion.tween_property(page, "position:x", drift, fall_seconds)
	motion.tween_property(page, "rotation", Vector3(-PI / 2, drift, 0), fall_seconds)
	(
		motion
		. tween_property(page, "position:y", -1.73, fall_seconds)
		. set_trans(Tween.TRANS_QUAD)
		. set_ease(Tween.EASE_IN)
	)
	motion.chain().tween_callback(page.queue_free)
