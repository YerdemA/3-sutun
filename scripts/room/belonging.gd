extends RefCounted

## Builds the things the player carries, as they are seen in the hand. The origin is the grip.

const Ink = preload("res://scripts/loneliness/trace_ink.gd")
const PHONE: PackedScene = preload("res://scenes/room/held_phone.tscn")
const WALLET: PackedScene = preload("res://assets/models/open_wallet.glb")
const CARD: PackedScene = preload("res://assets/models/erased_student_card.glb")
const SCARF: String = "res://assets/models/%s.glb"
## From the grip to the middle of the sheet, and to the top of a piece of cloth.
const SHEET: Vector3 = Vector3(0.06, 0.148, 0.0)
const CARD_SPOT: Vector3 = Vector3(0.06, 0.1, 0.0)
const CLOTH: Vector3 = Vector3(-0.005, 0.06, 0.02)
## The model hangs below its hands, which stay away.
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
			for hand: String in ["Arm", "Right"]:
				wallet.get_node(hand).free()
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
				_sheet(thing).add_child(Ink.sheet(id))
	return thing


static func lift(id: StringName) -> Vector3:
	if String(id).begins_with("scarf_"):
		return CLOTH_LIFT
	return SMALL_LIFT if id in [&"phone", &"wallet", &"student_card"] else Vector3.ZERO


static func _sheet(thing: Node3D) -> Node3D:
	var sheet: Node3D = Node3D.new()
	sheet.position = SHEET
	sheet.rotation.x = PI / 2
	thing.add_child(sheet)
	return sheet


static func _cloth(thing: Node3D, id: StringName) -> void:
	var cloth: Node3D = Node3D.new()
	cloth.position = CLOTH
	thing.add_child(cloth)
	cloth.add_child((load(SCARF % id) as PackedScene).instantiate())
	Ink.finish(cloth, true)
	if id == &"scarf_1":
		Ink.caption(cloth, id, Vector3(0, -.177, .036), .031)
