extends Resource

@export_group("Timing")
@export var duration_seconds: int
@export var min_cut_seconds: int
@export var max_cut_seconds: int
@export var first_round_first_correct_bonus_seconds: int
@export var extra_time_seconds: int

@export_group("Hints after completed rounds")
@export var desk_hint_after_round: int
@export var inner_voice_hint_after_round: int
@export var paper_removal_after_round: int
