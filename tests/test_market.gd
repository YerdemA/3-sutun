extends GutTest

const LAUNDRY: PackedScene = preload("res://scenes/lobby/laundry_suite.tscn")
const Market = preload("res://scripts/loneliness/market.gd")

var laundry: Node3D
var market: Market


func after_each() -> void:
	GameState.reset()


func _open(traces: int) -> void:
	for id: StringName in GameState.traces.config.all_ids().slice(0, traces):
		GameState.traces.collect(id)
	laundry = add_child_autofree(LAUNDRY.instantiate())
	market = laundry.get_node("MarketCorridor")
	market.begin()
	market.haunted = true
	await wait_physics_frames(2)


func _walk(index: int) -> void:
	market.follow(market.bends[index].global_position - Vector3(0, 1.2, 0), 0.1)


## Tries to stand on every spot of the way from the washing machines into the ring.
func _is_way_free() -> bool:
	var body: CapsuleShape3D = CapsuleShape3D.new()
	body.radius = 0.3
	body.height = 1.6
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = body
	for step: int in 25:
		query.transform.origin = Vector3(1.5 + step * 0.25, 0.9, 7.9)
		if not laundry.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			return false
	return true


func test_back_door_hides_a_wall_until_enough_traces() -> void:
	await _open(3)
	var door: Node3D = laundry.get_node("BackDoor")
	door.set_open(true)
	await wait_seconds(0.8)
	assert_false(_is_way_free())
	GameState.traces.collect(GameState.traces.config.all_ids()[3])
	await wait_physics_frames(3)
	assert_true(_is_way_free())


func test_following_the_voice_leads_back_to_the_start() -> void:
	await _open(4)
	watch_signals(market)
	for index: int in [1, 2, 3]:
		assert_eq(market.target, index)
		assert_true(market.lamps[index].visible)
		_walk(index)
	assert_eq(market.target, 0)
	assert_eq(market.laps, 0)
	assert_true(market.crowd.playing)
	_walk(0)
	assert_eq(market.laps, 1)
	assert_false(market.crowd.playing, "the market falls silent")
	market.follow(market.bends[0].global_position, market.config.market_quiet)
	assert_signal_emitted_with_parameters(market, "whispered", [&"whisper_market"])
	assert_eq(market.lamps.filter(func(lamp: OmniLight3D) -> bool: return lamp.visible).size(), 1)


func test_turning_around_does_not_bring_the_voice_closer() -> void:
	await _open(4)
	_walk(1)
	assert_eq(market.target, 2)
	_walk(0)
	assert_eq(market.target, 3)
	_walk(3)
	assert_eq(market.target, 2)


func test_the_ring_is_silent_outside_its_chapter() -> void:
	await _open(4)
	market.haunted = false
	_walk(1)
	assert_true(market.is_inside())
	assert_false(market.crowd.playing)
	assert_false(market.speaker.playing)
