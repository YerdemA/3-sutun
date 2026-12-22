extends GutTest

const PLAYER: PackedScene = preload("res://scenes/room/player.tscn")
const Player = preload("res://scripts/room/player.gd")

var player: Player


func before_each() -> void:
	player = PLAYER.instantiate()
	add_child_autofree(player)
	player.set_physics_process(false)
	player.camera.rotation = Vector3.ZERO


func _body(at: Vector3, usable: bool) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3.ONE * 0.2
	shape.shape = box
	body.add_child(shape)
	if usable:
		body.set_script(InteractiveBody)
	body.position = at
	add_child_autofree(body)
	watch_signals(body)
	return body


func test_uses_what_the_player_looks_at() -> void:
	var paper: StaticBody3D = _body(Vector3(0, 1.62, -1), true)
	await wait_physics_frames(2)
	player.interact()
	assert_signal_emitted_with_parameters(paper, "interacted", [player])


func test_ignores_things_out_of_reach_or_behind_a_wall() -> void:
	var far: StaticBody3D = _body(Vector3(0, 1.62, -4), true)
	await wait_physics_frames(2)
	player.interact()
	assert_signal_not_emitted(far, "interacted")
	var near: StaticBody3D = _body(Vector3(0, 1.62, -1.5), true)
	_body(Vector3(0, 1.62, -1), false)
	await wait_physics_frames(2)
	player.interact()
	assert_signal_not_emitted(near, "interacted")


func test_standing_on_a_body_counts_only_when_it_allows_it() -> void:
	var ground: StaticBody3D = _body(Vector3(0, -0.1, 0), true)
	await wait_physics_frames(2)
	player.interact()
	assert_signal_not_emitted(ground, "interacted")
	ground.set("works_underfoot", true)
	player.interact()
	assert_signal_emitted(ground, "interacted")


func test_a_button_in_view_wins_over_the_floor() -> void:
	var ground: StaticBody3D = _body(Vector3(0, -0.1, 0), true)
	ground.set("works_underfoot", true)
	var button: StaticBody3D = _body(Vector3(0, 1.62, -1), true)
	await wait_physics_frames(2)
	player.interact()
	assert_signal_emitted(button, "interacted")
	assert_signal_not_emitted(ground, "interacted")


func test_dot_follows_focus_and_clears_when_the_target_is_removed() -> void:
	var dot: Control = player.get_node("Focus/Dot")
	var trace: StaticBody3D = StaticBody3D.new()
	player._set_focus(trace)
	assert_true(dot.visible)
	trace.free()
	player._set_focus(null)
	assert_false(dot.visible)
	assert_null(player.focus)
