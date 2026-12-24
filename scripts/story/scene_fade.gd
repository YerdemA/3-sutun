class_name SceneFade
extends CanvasLayer

## Fades to black, changes the scene and fades back in. Removes itself afterwards.

const StoryConfig = preload("res://scripts/story/story_config.gd")
const CONFIG: StoryConfig = preload("res://data/story_config.tres")

var _shade: ColorRect = ColorRect.new()


## `seconds` below 0 takes the usual time.
static func change_to(
	tree: SceneTree, scene_path: String, color: Color = Color.BLACK, seconds: float = -1.0
) -> void:
	if tree.root.has_node("SceneFade"):
		return
	var fade: SceneFade = SceneFade.new()
	fade.name = "SceneFade"
	tree.root.add_child(fade)
	fade._shade.color = Color(color, 0.0)
	fade._run(scene_path, seconds if seconds >= 0.0 else CONFIG.fade_out_seconds)


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	_shade.color = Color(0, 0, 0, 0)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)


func _run(scene_path: String, seconds: float) -> void:
	await _tween_to(1.0, seconds)
	if get_tree().change_scene_to_file(scene_path) == OK:
		await get_tree().scene_changed
	await _tween_to(0.0, CONFIG.fade_in_seconds)
	queue_free()


func _tween_to(alpha: float, seconds: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_shade, "color:a", alpha, seconds)
	await tween.finished
