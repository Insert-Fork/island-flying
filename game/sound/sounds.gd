class_name Sounds
## Loads the sounds in game/sound/files by name.

const FOLDER: String = "res://game/sound/files/"


## A player for a sound that repeats without a gap.
static func loop(sound: String) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.name = sound.to_pascal_case()
	player.stream = looped(sound)
	player.volume_linear = 0.0
	return player


## A player for a sound that's heard once each time.
static func once(sound: String, volume: float = 1.0) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.name = sound.to_pascal_case()
	player.stream = load(FOLDER + sound + ".wav")
	player.volume_linear = volume
	return player


## A sound that comes from a place in the world and repeats.
static func place(sound: String, volume: float, farthest: float) -> AudioStreamPlayer3D:
	var player: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	player.name = sound.to_pascal_case()
	player.stream = looped(sound)
	player.volume_linear = volume
	player.unit_size = farthest * 0.12
	player.max_distance = farthest
	player.autoplay = true
	return player


static func looped(sound: String) -> AudioStreamWAV:
	var stream: AudioStreamWAV = load(FOLDER + sound + ".wav")
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	return stream
