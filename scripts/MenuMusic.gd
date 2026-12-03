extends AudioStreamPlayer

const SAMPLE_RATE := 22050.0
const BUFFER_SECONDS := 0.4
const CHORDS := [
	[220.0, 277.18, 329.63],
	[196.0, 246.94, 293.66],
	[174.61, 220.0, 261.63],
	[207.65, 261.63, 311.13]
]

var _playback: AudioStreamGeneratorPlayback
var _phase := 0.0


func _ready() -> void:
	bus = "Music"
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = SAMPLE_RATE
	generator.buffer_length = BUFFER_SECONDS
	stream = generator
	play()
	_playback = get_stream_playback()


func _process(_delta: float) -> void:
	if _playback == null:
		return

	while _playback.can_push_buffer(1):
		_playback.push_frame(_next_frame())


func _next_frame() -> Vector2:
	var beat := fmod(_phase / SAMPLE_RATE, 8.0)
	var chord = CHORDS[int(beat / 2.0) % CHORDS.size()]
	var sample := 0.0
	for frequency in chord:
		sample += sin(TAU * frequency * _phase / SAMPLE_RATE) * 0.045

	var pulse := sin(TAU * 55.0 * _phase / SAMPLE_RATE) * (0.025 if fmod(beat, 1.0) < 0.18 else 0.0)
	var shimmer := sin(TAU * (880.0 + chord[0]) * _phase / SAMPLE_RATE) * 0.012
	var fade = min(_phase / (SAMPLE_RATE * 2.0), 1.0)
	_phase += 1.0
	var value = (sample + pulse + shimmer) * fade
	return Vector2(value, value)
