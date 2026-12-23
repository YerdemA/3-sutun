extends Resource

## How the words of one voice stand on the screen.

@export var color: Color = Color(0.86, 0.84, 0.78)
@export var size: int = 26
## Written in capitals, for loudspeakers.
@export var is_loud: bool = false
@export var letters_per_second: float = 34.0
## Pixels each letter shivers.
@export var shiver: float = 0.0
## Pixels the letters stand out of the line.
@export var unrest: float = 0.6
## Share of the time a letter is missing.
@export var gaps: float = 0.0
