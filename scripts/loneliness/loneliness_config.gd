extends Resource

@export_group("Roll call")
## The first three names belong to the lost students. The last one is the player's.
@export_range(2, 8) var name_count: int
@export var silence_after_name: float
@export var answer_seconds: float
@export var repeat_delay: float
@export var reply_delay: float

## Seconds spent in a corridor before the loudspeaker starts.
@export var corridor_seconds: float = 40.0
@export var speaker_distance: float = 6.0

@export_group("Whispers")
## Whispers come from this close at most, always from the direction of Defne.
@export var whisper_reach: float = 7.0
@export var whisper_ids: Array[StringName]
@export var whisper_gap_min: float
@export var whisper_gap_max: float
## Metres to Defne at which whispers are fully clear and fully blurred.
@export var clear_distance: float
@export var blurred_distance: float
## Clarity stays in this narrow band so the player never notices the guidance.
@export_range(0, 1) var clarity_far: float
@export_range(0, 1) var clarity_near: float

@export_group("Market")
## Seconds of crowd noise between two announcements.
@export var call_gap: float = 6.0
## Metres to a bend at which the voice moves on to the next one.
@export var bend_reach: float = 2.6
@export var voice_speed: float = 9.0
@export var market_volume_db: float = -9.0
## Silence after the first full round.
@export var market_quiet: float = 14.0

@export_group("Rescue")
## The hidden door appears behind the player, at least this far away.
@export var door_distance: float = 3.5
## How close the character looks at her face and at the drawing hand.
@export var face_fov: float = 46.0
@export var heart_fov: float = 30.0
@export var approach_seconds: float = 1.6
@export var wrap_seconds: float = 2.4
@export var color_seconds: float = 4.5
@export var reach_seconds: float = 1.8
@export var draw_seconds: float = 3.6
## The hand is lifted to the eyes.
@export var lift_seconds: float = 1.3
@export var heart_seconds: float = 1.8
## Back to her face, then her line.
@export var face_seconds: float = 1.5
@export var line_seconds: float = 3.2
@export var farewell_seconds: float = 6.0
## The red of the scarf stays this much longer than Defne.
@export var scarf_seconds: float = 3.5
@export_range(0, 1) var faded_presence: float = 0.36
@export var warm_energy: float = 2.6

@export_group("Pages")
## How long a found page stays before the eyes, and the last page after all six.
@export var page_seconds: float = 3.2
@export var last_page_seconds: float = 5.0
@export var page_lift_seconds: float = 0.55

@export_group("Mirror")
@export var mirror_reach: float = 2.3
@export var look_grace: float
@export var seconds_per_light: float
