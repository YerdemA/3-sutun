extends Node

## Story progress shared by all scenes. Holds no visuals and never changes scenes.

signal chapter_changed(chapter: Chapter)
## Emitted when progress is worth saving.
signal checkpoint_reached

enum Chapter { INTRO, STRESS, LONELINESS, LONGING, ENDING }

const StoryConfig = preload("res://scripts/story/story_config.gd")

var config: StoryConfig = preload("res://data/story_config.tres")
var chapter: Chapter = Chapter.INTRO
var fallen_pillars: int = 0
## Pillar the player still has to see falling. 0 when there is none.
var pending_pillar: int = 0
var student_card_found: bool = false
var traces: TraceProgress = TraceProgress.new()


func _ready() -> void:
	reset()


func reset() -> void:
	chapter = config.first_chapter as Chapter
	fallen_pillars = 0
	pending_pillar = 0
	student_card_found = false
	traces.from_save([])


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


func to_save() -> Dictionary:
	return {
		"chapter": chapter,
		"fallen_pillars": fallen_pillars,
		"pending_pillar": pending_pillar,
		"student_card_found": student_card_found,
		"traces": traces.to_save(),
	}


## Returns false and keeps the current state when the data makes no sense.
func from_save(data: Dictionary) -> bool:
	var new_chapter: int = int(data.get("chapter", -1))
	var fallen: int = int(data.get("fallen_pillars", -1))
	var pending: int = int(data.get("pending_pillar", -1))
	if new_chapter < Chapter.INTRO or new_chapter > Chapter.ENDING:
		return false
	if fallen != maxi(new_chapter - 1, 0) or pending not in [0, new_chapter] or pending > 3:
		return false
	chapter = new_chapter as Chapter
	fallen_pillars = fallen
	pending_pillar = pending
	student_card_found = bool(data.get("student_card_found", false))
	var found: Variant = data.get("traces", [])
	traces.from_save(found if found is Array else [])
	return true
