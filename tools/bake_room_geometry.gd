extends SceneTree

const RoomFactory = preload("res://scripts/room/room_factory.gd")


func _initialize() -> void:
	var factory: RoomFactory = RoomFactory.new()
	var palette: PackedColorArray = RoomFactory.STYLE.get_meta("linen")
	for variant: int in palette.size():
		factory.create(variant).free()
	factory.release_templates()
	quit(
		ResourceSaver.save(
			factory.geometry, "res://assets/models/room_geometry.res", ResourceSaver.FLAG_COMPRESS
		)
	)
