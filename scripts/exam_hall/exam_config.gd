extends Resource

@export_group("Timing")
@export var duration_seconds: int
@export var min_cut_seconds: int
@export var max_cut_seconds: int
@export var first_round_first_correct_bonus_seconds: int
@export var extra_time_seconds: int
## Clock speed while a hidden cut is being paid off. Must be above 1.
@export var cut_clock_rate: float
## Darkness between two rounds, while the bell rings.
@export var round_break_seconds: float
## Once everything readable is solved, there is no use in waiting any longer.
@export var solved_seconds: float

@export_group("Paper")
## Up to this round every question can be solved. From then on one question more is lost
## in every round, from the last one upwards.
@export var clean_rounds: int
## Round in which the paper looks its worst.
@export var ruined_round: int

@export_group("Hands off")
## The hall calms down between these two, while the paper is left alone.
@export var calm_after_seconds: float
@export var calm_full_seconds: float

@export_group("Mood")
@export var outburst_min_round: int
@export var outburst_max_round: int
## Round at which pressure (light, calendar, inner voice) reaches 1.
@export var full_pressure_round: int

@export_group("Hints after completed rounds")
@export var desk_hint_after_round: int
@export var inner_voice_hint_after_round: int
@export var paper_removal_after_round: int
