class_name ANginRuntimeAudioController
extends RefCounted
## ANgin Runtime Audio Controller
##
## Handles all runtime audio playback (BGM + SFX) for ANginRuntime2D.

signal passage_finished

var _reference_node: Node
var _bgm_player: AudioStreamPlayer
var _bgm_fade_player: AudioStreamPlayer
var _passage_player: AudioStreamPlayer
var _bgm_tween: Tween
var _current_bgm_stream: AudioStream
var _bgm_target_volume_db: float = 0.0
var _sfx_players: Array[AudioStreamPlayer] = []
var _hovered_hotspot_count: int = 0


func _init(reference_node: Node, bgm_target_volume_db: float = 0.0) -> void:
	_reference_node = reference_node
	_bgm_target_volume_db = bgm_target_volume_db
	_init_audio_players()


func on_hotspot_interact(hotspot_definition: ANginHotspotDefinition) -> void:
	_play_hotspot_interact_sfx(hotspot_definition)


func on_hotspot_mouse_entered(hotspot_definition: ANginHotspotDefinition) -> void:
	_hovered_hotspot_count += 1
	_play_hotspot_enter_sfx(hotspot_definition)


func on_hotspot_mouse_exited(hotspot_definition: ANginHotspotDefinition) -> void:
	_hovered_hotspot_count = maxi(0, _hovered_hotspot_count - 1)
	_play_hotspot_exit_sfx(hotspot_definition)


func on_choice_mouse_entered() -> void:
	var stream: AudioStream = (
		ANgin.GameDefinition.audio_default_hotspot_enter_sfx if ANgin.GameDefinition else null
	)
	play_sfx(stream)


func on_choice_mouse_exited() -> void:
	var stream: AudioStream = (
		ANgin.GameDefinition.audio_default_hotspot_exit_sfx if ANgin.GameDefinition else null
	)
	play_sfx(stream)


func on_choice_pressed() -> void:
	var stream: AudioStream = (
		ANgin.GameDefinition.audio_default_hotspot_interact_sfx if ANgin.GameDefinition else null
	)
	play_sfx(stream)


func on_gui_interact() -> void:
	if _hovered_hotspot_count > 0:
		return
	_play_empty_click_sfx()


func on_location_changed(location_definition: Variant) -> void:
	reset_hover_state()
	stop_passage()
	_handle_location_bgm(location_definition)


func on_scene_changed() -> void:
	reset_hover_state()
	stop_passage()


func start_default_bgm() -> void:
	if _bgm_player.playing:
		return
	var default_stream: AudioStream = (
		ANgin.GameDefinition.audio_default_bgm if ANgin.GameDefinition else null
	)
	if default_stream:
		_play_bgm_stream(default_stream, false)


func on_passage_bgm_changed(bgm_stream: AudioStream) -> void:
	if bgm_stream:
		_play_bgm_stream(bgm_stream, true)


func play_passage(stream: AudioStream) -> void:
	stop_passage()
	if not stream:
		call_deferred("_emit_passage_finished_deferred")
		return
	_passage_player.stream = stream
	_passage_player.play()


func stop_passage() -> void:
	if not _passage_player:
		return
	_passage_player.stop()


func replay_passage() -> void:
	if not _passage_player:
		return
	_passage_player.play()


func get_passage_playback_position() -> float:
	if not _passage_player or not _passage_player.playing:
		return 0.0
	return _passage_player.get_playback_position()


func get_passage_duration() -> float:
	if not _passage_player or not _passage_player.stream:
		return 0.0
	return _passage_player.stream.get_length()


func is_passage_playing() -> bool:
	return _passage_player != null and _passage_player.playing


func reset_hover_state() -> void:
	_hovered_hotspot_count = 0


func _init_audio_players() -> void:
	var bgm_bus: String = ANgin.GameDefinition.audio_bgm_bus if ANgin.GameDefinition else "Master"
	var sfx_bus: String = ANgin.GameDefinition.audio_sfx_bus if ANgin.GameDefinition else "Master"

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = &"BGM_Player"
	_bgm_player.volume_db = _bgm_target_volume_db
	_bgm_player.bus = bgm_bus
	_reference_node.add_child(_bgm_player)

	_bgm_fade_player = AudioStreamPlayer.new()
	_bgm_fade_player.name = &"BGM_Player_Fade"
	_bgm_fade_player.volume_db = _bgm_target_volume_db
	_bgm_fade_player.bus = bgm_bus
	_reference_node.add_child(_bgm_fade_player)

	_passage_player = AudioStreamPlayer.new()
	_passage_player.name = &"Passage_Player"
	_passage_player.bus = sfx_bus
	_reference_node.add_child(_passage_player)
	_passage_player.finished.connect(_on_passage_finished)

	_init_sfx_pool()


func _init_sfx_pool() -> void:
	for player: AudioStreamPlayer in _sfx_players:
		if is_instance_valid(player):
			player.name = "FREED"
			player.queue_free()
	_sfx_players.clear()

	var sfx_bus: String = ANgin.GameDefinition.audio_sfx_bus if ANgin.GameDefinition else "Master"
	var max_players: int = _get_max_concurrent_sfx()
	for i: int in range(max_players):
		var sfx_player := AudioStreamPlayer.new()
		sfx_player.name = "SFX_Player_%s" % i
		sfx_player.bus = sfx_bus
		_reference_node.add_child(sfx_player)
		_sfx_players.append(sfx_player)


func _get_max_concurrent_sfx() -> int:
	if ANgin.GameDefinition:
		return maxi(1, ANgin.GameDefinition.audio_max_concurrent_sfx)
	return ANginAudio.DEFAULT_MAX_CONCURRENT_SFX


func _get_bgm_crossfade_duration() -> float:
	if ANgin.GameDefinition:
		return maxf(0.0, ANgin.GameDefinition.audio_bgm_crossfade_duration)
	return ANginAudio.DEFAULT_BGM_CROSSFADE_DURATION


func play_sfx(stream: AudioStream) -> void:
	if not stream:
		return
	var available_player: AudioStreamPlayer = _get_available_sfx_player()
	if not available_player:
		ANginLog.debug(["ANginRuntimeAudioController: SFX pool exhausted, skipping playback"])
		return
	available_player.stream = stream
	available_player.play()


func _get_available_sfx_player() -> AudioStreamPlayer:
	for player: AudioStreamPlayer in _sfx_players:
		if not player.playing:
			return player
	return null


func _play_hotspot_enter_sfx(hotspot_definition: ANginHotspotDefinition) -> void:
	var fallback: AudioStream = (
		ANgin.GameDefinition.audio_default_hotspot_enter_sfx if ANgin.GameDefinition else null
	)
	var stream: AudioStream = ANginAudio.resolve_stream(
		hotspot_definition.sfx_mouse_entered if hotspot_definition else null, fallback
	)
	play_sfx(stream)


func _play_hotspot_exit_sfx(hotspot_definition: ANginHotspotDefinition) -> void:
	var fallback: AudioStream = (
		ANgin.GameDefinition.audio_default_hotspot_exit_sfx if ANgin.GameDefinition else null
	)
	var stream: AudioStream = ANginAudio.resolve_stream(
		hotspot_definition.sfx_mouse_exited if hotspot_definition else null, fallback
	)
	play_sfx(stream)


func _play_hotspot_interact_sfx(hotspot_definition: ANginHotspotDefinition) -> void:
	var fallback: AudioStream = (
		ANgin.GameDefinition.audio_default_hotspot_interact_sfx if ANgin.GameDefinition else null
	)
	var stream: AudioStream = ANginAudio.resolve_stream(
		hotspot_definition.sfx_interact if hotspot_definition else null, fallback
	)
	play_sfx(stream)


func _play_empty_click_sfx() -> void:
	var stream: AudioStream = (
		ANgin.GameDefinition.audio_empty_click_sfx if ANgin.GameDefinition else null
	)
	play_sfx(stream)


func _handle_location_bgm(location_definition: Variant) -> void:
	if not location_definition:
		return

	if location_definition.bgm_stream:
		_play_bgm_stream(location_definition.bgm_stream, true)
		return

	if _bgm_player.playing:
		return

	var default_stream: AudioStream = (
		ANgin.GameDefinition.audio_default_bgm if ANgin.GameDefinition else null
	)
	if default_stream:
		_play_bgm_stream(default_stream, false)


func _play_bgm_stream(stream: AudioStream, allow_crossfade: bool) -> void:
	if not stream:
		return

	if _current_bgm_stream == stream and _bgm_player.playing:
		return

	var crossfade_duration: float = _get_bgm_crossfade_duration()
	if not allow_crossfade or not _bgm_player.playing or crossfade_duration <= 0.0:
		_stop_bgm_tween()
		_bgm_fade_player.stop()
		_bgm_player.stop()
		_bgm_player.stream = stream
		_bgm_player.volume_db = _bgm_target_volume_db
		_bgm_player.play()
		_current_bgm_stream = stream
		return

	_crossfade_to_bgm(stream, crossfade_duration)


func _crossfade_to_bgm(stream: AudioStream, duration: float) -> void:
	_stop_bgm_tween()

	_bgm_fade_player.stop()
	_bgm_fade_player.stream = _bgm_player.stream
	_bgm_fade_player.volume_db = _bgm_player.volume_db
	if _bgm_fade_player.stream:
		_bgm_fade_player.play(_bgm_player.get_playback_position())

	_bgm_player.stop()
	_bgm_player.stream = stream
	_bgm_player.volume_db = ANginAudio.MIN_VOLUME_DB
	_bgm_player.play()

	_bgm_tween = _reference_node.create_tween().set_parallel(true)
	_bgm_tween.tween_property(_bgm_player, "volume_db", _bgm_target_volume_db, duration)
	if _bgm_fade_player.playing:
		_bgm_tween.tween_property(_bgm_fade_player, "volume_db", ANginAudio.MIN_VOLUME_DB, duration)
	_bgm_tween.finished.connect(_on_bgm_crossfade_finished, CONNECT_ONE_SHOT)

	_current_bgm_stream = stream


func _stop_bgm_tween() -> void:
	if _bgm_tween:
		_bgm_tween.kill()
		_bgm_tween = null


func _on_bgm_crossfade_finished() -> void:
	_bgm_fade_player.stop()
	_bgm_fade_player.volume_db = _bgm_target_volume_db
	_bgm_tween = null


func _on_passage_finished() -> void:
	passage_finished.emit()


func _emit_passage_finished_deferred() -> void:
	passage_finished.emit()
