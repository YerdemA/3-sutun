extends Resource

## What the graphics card is spared. All places are in the space of the block.

@export_group("Floors")
## From the top of a floor to the middle of its slab.
@export var slab_depth: float = 0.2
## x and z of the slabs without a stair or a lift in them.
@export var solid_everywhere: Array[Rect2] = [
	Rect2(-22.9, -11, 45.8, 3),
	Rect2(-22.9, -17.2, 8.4, 6.2),
	Rect2(14.5, -17.2, 8.4, 6.2),
	Rect2(-22.9, -8, 8.4, 7.8),
	Rect2(14.5, -8, 8.4, 7.8)
]
@export var solid_upstairs: Array[Rect2] = [Rect2(-9, -8, 18, 7.8), Rect2(-4.4, -19, 8.8, 8)]
## In the ground between the garden and the cellar.
@export var cellar_front: AABB = AABB(Vector3(-23, -3.6, 0.85), Vector3(46, 2.2, 0.1))

@export_group("Small things")
## Whatever is longer is always drawn, in metres.
@export var small: float = 1.2
@export var reach_per_metre: float = 60.0
@export var least_reach: float = 14.0
@export var reach_margin: float = 1.0
## Kinds of ps1_surface that glow.
@export var shining: Array[int] = [5, 6, 13]
