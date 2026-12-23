extends Node

## Story progress shared by all scenes. Holds no visuals and never changes scenes.

signal chapter_changed(chapter: Chapter)
## Emitted when progress is worth saving.
signal checkpoint_reached

enum Chapter { INTRO, STRESS, LONELINESS, LONGING, ENDING }

const MEMORIES: int = 3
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
## Set by a place on its way out, so the next one knows where the player comes in. Not saved.
var came_from: StringName


func _ready() -> void:
	reset()


func reset() -> void:
	chapter = config.first_chapter as Chapter
	fallen_pillars = 0
	pending_pillar = 0
	student_card_found = false
	memories_seen = 0
	mother_called = false
	came_from = &""
	traces.from_save([])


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
	return true
