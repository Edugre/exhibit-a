extends AudioStreamPlayer
## The chase music: a tense, driving loop (assets/music/chase_loop.wav, from tools/audio/make_chase_music.py)
## that comes in while the librarian is chasing someone and fades away once she gives up.
## Cosmetic only. It reads GameState.guard_alerted, which the host already syncs to every peer (only the
## librarian raises it: staff ring their bell instead), so nothing extra goes over the network.
## Every new chase starts the loop from the top; a catch cuts it off at once.

const FULL_DB := -3.0
const FADE_IN := 0.6    # seconds from silence to full
const FADE_OUT := 2.5   # seconds from full to silence once she gives up, or the heist is won
const CUT := 0.12       # seconds to silence when she catches someone

var _level := 0.0


func _ready() -> void:
	bus = &"Effects"
	volume_db = linear_to_db(0.0001)


func _process(delta: float) -> void:
	var chasing := GameState.phase == GameState.Phase.PLAYING and GameState.guard_alerted
	if chasing:
		if not playing:
			play()
		_level = minf(_level + delta / FADE_IN, 1.0)
	elif playing:
		var fade := CUT if GameState.phase == GameState.Phase.LOST else FADE_OUT
		_level = maxf(_level - delta / fade, 0.0)
		if _level == 0.0:
			stop()
	volume_db = FULL_DB + linear_to_db(maxf(_level, 0.0001))
