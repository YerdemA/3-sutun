extends Node

## Story progress shared by all scenes. Holds no visuals and never changes scenes.

signal chapter_changed(chapter: Chapter)
## Emitted when progress is worth saving.
signal checkpoint_reached
## The player has something new. `is_seen` is false for what goes straight into the pocket.
signal item_kept(id: StringName, is_seen: bool)
signal item_given(id: StringName)

enum Chapter { INTRO, STRESS, LONELINESS, LONGING, ENDING }

const MEMORIES: int = 3
## The door that the six torn pages make together.
const DOOR_PAGE: StringName = &"page_7"
## `came_from` when the pause menu asks for a new game: the board is skipped.
const NEW_GAME: StringName = &"new_game"
const StoryConfig = preload("res://scripts/story/story_config.gd")

var config: StoryConfig = preload("res://data/story_config.tres")
var chapter: Chapter = Chapter.INTRO
var fallen_pillars: int = 0
## Pillar the player still has to see falling. 0 when there is none.
var pending_pillar: int = 0
var student_card_found: bool = false
## Home videos of the mother the player has watched to the end, 0 to 3.
var memories_seen: int = 0
## The figure in the last classroom has asked for the hair.
var mother_called: bool = false
var traces: TraceProgress = TraceProgress.new()
## Everything the player carries, in the order it was found.
var belongings: Array[StringName] = []
## Set by a place on its way out, so the next one knows where the player comes in. Not saved.
var came_from: StringName
## The last corridor the player walked in: floor, x, z and the turn of the body. Empty means
## the own room.
var spot: Array[float] = []


func _ready() -> void:
	traces.trace_found.connect(_on_trace_found)
	reset()


func reset() -> void:
	chapter = config.first_chapter as Chapter
	fallen_pillars = 0
	pending_pillar = 0
	student_card_found = false
	memories_seen = 0
	mother_called = false
	came_from = &""
	spot.clear()
	traces.from_save([])
	belongings.clear()


## A new game begins at the garden gate, on the evening before.
func begin_story() -> void:
	reset()
	chapter = Chapter.INTRO


## The night begins. The next scene plays the waking.
func fall_asleep() -> void:
	chapter = Chapter.STRESS
	came_from = &"sleep"


## The feeling of `finished` is overcome. Its pillar falls once the player looks at it.
func finish_chapter(finished: Chapter) -> bool:
	if finished != chapter or pending_pillar > 0:
		return false
	if chapter < Chapter.STRESS or chapter > Chapter.LONGING:
		return false
	pending_pillar = chapter
	# A chapter that is over goes on in the own room.
	spot.clear()
	checkpoint_reached.emit()
	return true


func confirm_pillar_fall(index: int) -> void:
	if index != pending_pillar or index == 0:
		return
	fallen_pillars = index
	pending_pillar = 0
	chapter = (index + 1) as Chapter
	chapter_changed.emit(chapter)
	checkpoint_reached.emit()


func find_student_card() -> void:
	if not student_card_found:
		student_card_found = true
		checkpoint_reached.emit()


func keep(id: StringName, is_seen: bool = true) -> void:
	if has_item(id):
		return
	belongings.append(id)
	item_kept.emit(id, is_seen)
	checkpoint_reached.emit()


func has_item(id: StringName) -> bool:
	return id in belongings


## Something is handed over or left behind.
func give(id: StringName) -> void:
	if has_item(id):
		belongings.erase(id)
		item_given.emit(id)
		checkpoint_reached.emit()


## Writing stays on its wall, everything else is taken along.
func _on_trace_found(id: StringName, _total: int) -> void:
	if id in traces.config.writing_ids:
		return
	keep(id)
	if id in traces.config.page_ids and traces.is_room_revealed():
		keep(DOOR_PAGE)


## The videos only count in their order.
func see_memory(index: int) -> void:
	if chapter == Chapter.LONGING and index == memories_seen + 1 and index <= MEMORIES:
		memories_seen = index
		checkpoint_reached.emit()


func hear_call() -> void:
	if memories_seen == MEMORIES and not mother_called:
		mother_called = true
		checkpoint_reached.emit()


func to_save() -> Dictionary:
	return {
		"chapter": chapter,
		"fallen_pillars": fallen_pillars,
		"pending_pillar": pending_pillar,
		"student_card_found": student_card_found,
		"memories_seen": memories_seen,
		"mother_called": mother_called,
		"traces": traces.to_save(),
		"belongings": belongings.map(func(id: StringName) -> String: return String(id)),
		"spot": spot.duplicate(),
	}


func is_valid_save(data: Dictionary) -> bool:
	var saved: int = int(data.get("chapter", -1))
	var pending: int = int(data.get("pending_pillar", -1))
	if saved < Chapter.INTRO or saved > Chapter.ENDING:
		return false
	if int(data.get("fallen_pillars", -1)) != maxi(saved - 1, 0):
		return false
	return pending in [0, saved] and pending <= 3


## Returns false and keeps the current state when the data makes no sense.
func from_save(data: Dictionary) -> bool:
	if not is_valid_save(data):
		return false
	chapter = int(data["chapter"]) as Chapter
	fallen_pillars = int(data["fallen_pillars"])
	pending_pillar = int(data["pending_pillar"])
	student_card_found = bool(data.get("student_card_found", false))
	memories_seen = clampi(int(data.get("memories_seen", 0)), 0, MEMORIES)
	mother_called = memories_seen == MEMORIES and bool(data.get("mother_called", false))
	var found: Variant = data.get("traces", [])
	traces.from_save(found if found is Array else [])
	var carried: Variant = data.get("belongings", [])
	belongings.clear()
	for id: Variant in carried if carried is Array else []:
		belongings.append(StringName(str(id)))
	spot.clear()
	var last: Variant = data.get("spot", [])
	if last is Array and last.size() == 4:
		if last.all(func(part: Variant) -> bool: return part is float and is_finite(part)):
			spot.assign(last)
	# Saved before the phone and the wallet were taken: the night starts with waking up.
	came_from = &"sleep" if chapter == Chapter.STRESS and belongings.is_empty() else &""
	return true
