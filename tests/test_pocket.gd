extends GutTest

const PLAYER: PackedScene = preload("res://scenes/room/player.tscn")
const THOUGHTS: DialogueResource = preload("res://dialogue/findings.dialogue")
const Belonging = preload("res://scripts/room/belonging.gd")

var player: CharacterBody3D
var pocket: Node3D


func before_each() -> void:
	GameState.reset()
	player = PLAYER.instantiate()
	add_child_autofree(player)
	pocket = player.get_node("Pocket")
	pocket.config = pocket.config.duplicate()
	pocket.config.lift_seconds = 0.05
	pocket.config.look_seconds = 0.3


func after_each() -> void:
	GameState.reset()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _press(key: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	pocket._unhandled_input(event)


func _everything() -> Array[StringName]:
	var ids: Array[StringName] = [
		&"note", &"plan", &"phone", &"wallet", &"student_card", GameState.DOOR_PAGE
	]
	ids.append_array(GameState.traces.config.page_ids)
	ids.append_array(GameState.traces.config.scarf_ids)
	return ids


func test_a_find_stays_in_the_hand_until_the_player_puts_it_away() -> void:
	GameState.keep(&"note")
	await wait_seconds(0.8)
	assert_eq(pocket.shown, &"note")
	assert_true(pocket.visible)
	_press(KEY_G)
	await wait_seconds(0.15)
	assert_false(pocket.visible)
	assert_true(GameState.has_item(&"note"), "it is still in the pocket")


func test_tab_goes_through_everything_and_starts_again() -> void:
	_press(KEY_TAB)
	assert_eq(pocket.shown, &"")
	for id: StringName in [&"phone", &"wallet", &"note"]:
		GameState.keep(id, false)
	assert_eq(pocket.shown, &"", "nothing jumps into the hand")
	for id: StringName in [&"phone", &"wallet", &"note", &"phone"]:
		_press(KEY_TAB)
		assert_eq(pocket.shown, id)
	await wait_seconds(0.2)
	assert_true(pocket.visible)


func test_two_finds_are_shown_one_after_the_other() -> void:
	GameState.keep(&"page_6")
	GameState.keep(GameState.DOOR_PAGE)
	assert_eq(pocket.shown, &"page_6")
	await wait_seconds(0.6)
	assert_eq(pocket.shown, GameState.DOOR_PAGE)


func test_a_scene_needs_both_hands() -> void:
	GameState.keep(&"note")
	await wait_seconds(0.2)
	player.set_held(true)
	await wait_seconds(0.7)
	assert_false(pocket.visible)
	player.set_held(false)
	await wait_seconds(0.7)
	assert_true(pocket.visible, "back in the hand")


func test_what_is_given_leaves_the_hand() -> void:
	GameState.keep(&"scarf_5")
	watch_signals(GameState)
	GameState.give(&"scarf_5")
	assert_signal_emitted(GameState, "checkpoint_reached", "a gift is saved")
	await wait_seconds(0.2)
	assert_false(pocket.visible)
	assert_false(GameState.has_item(&"scarf_5"))


func test_the_six_pages_make_the_door() -> void:
	for id: StringName in GameState.traces.config.page_ids:
		assert_false(GameState.has_item(GameState.DOOR_PAGE))
		GameState.traces.collect(id)
	assert_true(GameState.has_item(GameState.DOOR_PAGE))


func test_everything_can_be_held_and_has_a_thought() -> void:
	for id: StringName in _everything():
		var thing: Node3D = Belonging.build(id)
		assert_gt(thing.find_children("*", "MeshInstance3D", true, false).size(), 0, id)
		add_child_autofree(thing)
		if id != &"phone":
			assert_has(THOUGHTS.get_cues(), String(id))
	for id: StringName in GameState.traces.config.writing_ids:
		assert_has(THOUGHTS.get_cues(), String(id))


func test_a_find_is_thought_about() -> void:
	var voice: Node = player.get_node("InnerVoice")
	voice.pause_seconds = 0.05
	GameState.keep(&"note")
	await wait_seconds(0.4)
	assert_true(voice.get_node("Subtitles").caption.visible)


func test_the_pocket_is_saved() -> void:
	GameState.keep(&"wallet")
	GameState.keep(&"note")
	var data: Dictionary = JSON.parse_string(JSON.stringify(GameState.to_save()))
	GameState.reset()
	assert_true(GameState.belongings.is_empty())
	assert_true(GameState.from_save(data))
	assert_eq(GameState.belongings, [&"wallet", &"note"] as Array[StringName])


## Fingertips and thumb end here in the model of the hand.
func test_the_hand_really_holds_everything() -> void:
	for id: StringName in _everything():
		var thing: Node3D = add_child_autofree(Belonging.build(id))
		if thing.find_child("Hand", true, false):
			continue
		var low: float = INF
		var high: float = -INF
		for part: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
			var box: AABB = part.global_transform * part.get_aabb()
			low = minf(low, box.position.y)
			high = maxf(high, box.end.y)
		assert_lt(low, 0.015, "%s hangs over the hand" % id)
		assert_gt(high, 0.015, "%s hangs under the hand" % id)


func test_a_torn_note_is_held_by_what_is_left_of_it() -> void:
	assert_gt(Belonging._lower_edge(&"note"), -0.12, "its lower part is torn off")
	assert_lt(Belonging._lower_edge(&"page_1"), -0.16)
