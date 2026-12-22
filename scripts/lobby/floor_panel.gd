extends CanvasLayer

signal selected(index: int)

const SETTINGS: Resource = preload("res://data/lift.tres")
var _actor: CharacterBody3D


func present(actor: CharacterBody3D, stops: PackedStringArray, current: int) -> void:
	_actor = actor
	actor.set_process_unhandled_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	layer = 10
	var center: CenterContainer = CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame: PanelContainer = PanelContainer.new()
	center.add_child(frame)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("20282b")
	style.border_color = Color("999590")
	style.set_border_width_all(3)
	style.set_content_margin_all(18)
	frame.add_theme_stylebox_override("panel", style)
	var column: VBoxContainer = VBoxContainer.new()
	frame.add_child(column)
	var title: Label = Label.new()
	title.text = SETTINGS.get_meta("panel_title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var keys: GridContainer = GridContainer.new()
	keys.columns = 3
	column.add_child(keys)
	for row: int in range(ceili(stops.size() / 3.0) - 1, -1, -1):
		for slot: int in 3:
			var index: int = row * 3 + slot
			if index >= stops.size():
				keys.add_child(Control.new())
				continue
			var key: Button = Button.new()
			key.name = "Floor%d" % index
			key.text = stops[index]
			key.custom_minimum_size = Vector2(68, 48)
			key.disabled = index == current
			key.add_theme_color_override("font_disabled_color", Color("73edab"))
			key.pressed.connect(_close.bind(index))
			keys.add_child(key)
	var cancel: Button = Button.new()
	cancel.text = SETTINGS.get_meta("dismiss")
	cancel.pressed.connect(_close.bind(-1))
	column.add_child(cancel)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close(-1)


func _close(index: int) -> void:
	_actor.set_process_unhandled_input(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if index >= 0:
		selected.emit(index)
	queue_free()
