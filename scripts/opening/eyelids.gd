extends CanvasLayer

## The lids of the player. 0 is wide open, 1 is shut.

var closed: float = 0.0:
	set(value):
		closed = clampf(value, 0.0, 1.0)
		visible = closed > 0.0
		(_shade.material as ShaderMaterial).set_shader_parameter("closed", closed)

@onready var _shade: ColorRect = $Shade


func _ready() -> void:
	closed = 0.0


func move_to(share: float, seconds: float) -> void:
	var move: Tween = create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(self, "closed", share, seconds)
	await move.finished


## Fights against sleep and loses: each pair is how far the lids go, and how long it takes.
func give_in(steps: Array[Vector2]) -> void:
	for step: Vector2 in steps:
		await move_to(step.x, step.y)
