extends RefCounted

## Builds the things the player carries, as they are seen in the hand. The origin is the grip.

const Ink = preload("res://scripts/loneliness/trace_ink.gd")
const PHONE: PackedScene = preload("res://scenes/room/held_phone.tscn")
const WALLET: PackedScene = preload("res://assets/models/open_wallet.glb")
const CARD: PackedScene = preload("res://assets/models/erased_student_card.glb")
const SCARF: String = "res://assets/models/%s.glb"
## The thumb and the fingers close here, this far above the edge of what they hold.
const GRIP: float = 0.022
## From the grip to the middle of the sheet, and to the top of a piece of cloth.
const SHEET_ASIDE: float = 0.06
const CARD_SPOT: Vector3 = Vector3(0.045, 0.024, 0.0)
const CLOTH: Vector3 = Vector3(-0.005, 0.045, 0.0)
## The inner side of the thumb. The front of a cloth lies against it.
const THUMB: float = 0.024
## A wide cloth is held near its left edge, so that the hand does not cover its letters.
const WIDE: float = 0.12
const WIDE_ASIDE: float = 0.05
const WALLET_SPOT: Vector3 = Vector3(0.05, 0.2, 0.0)
## How much higher than a sheet these are held, in front of the eyes.
const CLOTH_LIFT: Vector3 = Vector3(0.03, 0.115, -0.07)
const SMALL_LIFT: Vector3 = Vector3(0.025, 0.05, 0.0)


static func build(id: StringName) -> Node3D:
	var thing: Node3D = Node3D.new()
	match id:
		&"phone":
			thing.free()
			return PHONE.instantiate()
		&"wallet":
			var wallet: Node3D = WALLET.instantiate()
			wallet.position = WALLET_SPOT
			wallet.get_node("Right").free()
			# It lies on a hand of its own.
			var hand: Node = wallet.get_node("Arm")
			hand.name = "Hand"
			thing.add_child(wallet)
		&"student_card":
			var card: Node3D = CARD.instantiate()
			card.position = CARD_SPOT
			card.rotation.x = PI / 2
			thing.add_child(card)
		_:
			if String(id).begins_with("scarf_"):
				_cloth(thing, id)
			else:
				_sheet(thing, id).add_child(Ink.sheet(id))
	return thing


static func lift(id: StringName) -> Vector3:
	if String(id).begins_with("scarf_"):
		return CLOTH_LIFT
	return SMALL_LIFT if id in [&"phone", &"wallet", &"student_card"] else Vector3.ZERO


static func _sheet(thing: Node3D, id: StringName) -> Node3D:
	var sheet: Node3D = Node3D.new()
	sheet.position = Vector3(SHEET_ASIDE, -GRIP - _lower_edge(id), 0.0)
	sheet.rotation.x = PI / 2
	thing.add_child(sheet)
	return sheet


## Where the paper ends over the hand, from the middle of the sheet. Torn ones end early.
static func _lower_edge(id: StringName) -> float:
	var picture: Image = (load(Ink.HAND % id) as Texture2D).get_image()
	if picture.is_compressed():
		picture.decompress()
	var column: int = int((0.5 - SHEET_ASIDE / Ink.SHEET.x) * picture.get_width())
	var row: int = picture.get_height() - 1
	while row > 0 and picture.get_pixel(column, row).a < 0.5:
		row -= 1
	return (0.5 - float(row + 1) / picture.get_height()) * Ink.SHEET.y


static func _cloth(thing: Node3D, id: StringName) -> void:
	var cloth: Node3D = Node3D.new()
	cloth.position = CLOTH
	thing.add_child(cloth)
	cloth.add_child((load(SCARF % id) as PackedScene).instantiate())
	for part: MeshInstance3D in cloth.find_children("*", "MeshInstance3D", true, false):
		var size: AABB = part.transform * part.mesh.get_aabb()
		cloth.position.z = THUMB - size.end.z
		if size.size.x > WIDE:
			cloth.position.x = WIDE_ASIDE
	Ink.finish(cloth, true)
	if id == &"scarf_1":
		Ink.caption(cloth, id, Vector3(0, -.177, .036), .031)
