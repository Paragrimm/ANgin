@tool
class_name ANginAudio
extends RefCounted
## ANgin Audio
##
## Shared audio constants and helpers for editor and runtime code.

const FILE_FILTERS: Array[String] = ["*.ogg", "*.wav", "*.mp3", "*.tres", "*.res"]
const FILE_HINT_STRING: String = "*.ogg,*.wav,*.mp3,*.tres,*.res"
const MIN_VOLUME_DB: float = -80.0
const DEFAULT_BGM_CROSSFADE_DURATION: float = 0.5
const DEFAULT_MAX_CONCURRENT_SFX: int = 8


static func resolve_stream(primary_stream: AudioStream, fallback_stream: AudioStream) -> AudioStream:
	if primary_stream:
		return primary_stream
	return fallback_stream
