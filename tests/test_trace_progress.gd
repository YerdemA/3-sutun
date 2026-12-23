extends GutTest

var traces: TraceProgress


func before_each() -> void:
	traces = TraceProgress.new()
	watch_signals(traces)


func _collect(count: int, ids: Array[StringName]) -> void:
	for index: int in range(count):
		traces.collect(ids[index])


func test_there_are_fifteen_unique_traces() -> void:
	var unique: Dictionary[StringName, bool] = {}
	for id: StringName in traces.config.all_ids():
		unique[id] = true
	assert_eq(unique.size(), 15)


func test_areas_open_by_count_in_any_order() -> void:
	var ids: Array[StringName] = traces.config.all_ids()
	ids.reverse()
	_collect(3, ids)
	assert_false(traces.is_area_open(&"girls_corridor"))
	_collect(4, ids)
	assert_true(traces.is_area_open(&"girls_corridor"))
	assert_eq(traces.top_floor(), 2, "the floors open step by step")
	_collect(5, ids)
	assert_eq(traces.top_floor(), 6)
	_collect(9, ids)
	assert_eq(traces.top_floor(), -1, "no limit any more")
	assert_signal_emit_count(traces, "area_opened", 1)


func test_room_appears_only_with_all_six_pages() -> void:
	_collect(4, traces.config.scarf_ids)
	_collect(4, traces.config.writing_ids)
	_collect(5, traces.config.page_ids)
	assert_signal_not_emitted(traces, "room_revealed")
	_collect(6, traces.config.page_ids)
	assert_signal_emit_count(traces, "room_revealed", 1)


func test_last_scarf_piece_waits_for_the_door_and_completes_the_scarf() -> void:
	assert_false(traces.collect(&"scarf_5"))
	_collect(6, traces.config.page_ids)
	assert_false(traces.is_scarf_complete())
	assert_true(traces.collect(&"scarf_5"))
	assert_true(traces.is_scarf_complete(), "missed pieces must not block the rescue")
	assert_signal_emit_count(traces, "scarf_completed", 1)


func test_duplicates_and_unknown_traces_do_not_count() -> void:
	assert_true(traces.collect(&"page_1"))
	assert_false(traces.collect(&"page_1"))
	assert_false(traces.collect(&"missing"))
	assert_eq(traces.total(), 1)


func test_save_round_trip_is_silent() -> void:
	_collect(6, traces.config.page_ids)
	var stored: Variant = JSON.parse_string(JSON.stringify(traces.to_save()))
	var loaded: TraceProgress = TraceProgress.new()
	watch_signals(loaded)
	loaded.from_save(stored)
	assert_eq(loaded.total(), 6)
	assert_true(loaded.is_room_revealed())
	assert_signal_not_emitted(loaded, "room_revealed")
