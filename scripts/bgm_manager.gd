class_name BgmManager
extends Node

signal track_changed(track: Track, is_external: bool)
signal bgm_selection_changed(selected_bgm_id: String, active_bgm_id: String)

enum Track {
	NONE,
	LOBBY,
	BATTLE,
	AWAKENING,
	VICTORY,
}

const SAMPLE_RATE := 22050
const SILENT_DB := -80.0
const DEFAULT_VOLUME_DB := -10.0
const DEFAULT_LINEAR_VOLUME := 0.85

const SETTINGS_PATH := "user://emped_audio_settings.json"
const SETTINGS_PATH_HEADLESS := "user://emped_audio_settings_headless.json"
const SETTINGS_SCHEMA_VERSION := 1

# Data-driven selectable BGM catalog (swap .ogg files anytime without code edits)
const BGM_CATALOG: Array[Dictionary] = [
	{
		"id": "dawn_plaza",
		"title": "여명의 정원",
		"subtitle": "로비·본부 · 어쿠스틱 기타 & 우든 플룻",
		"mood": "서정 · 평온",
		"path": "res://assets/audio/bgm/bgm_dawn_plaza.ogg",
		"fallback_paths": ["res://assets/audio/lobby.ogg", "res://assets/audio/bgm_lobby.ogg"],
		"fallback_track": Track.LOBBY,
		"loop": true,
		"bpm": 96,
		"recommended_context": "로비·본부",
	},
	{
		"id": "temple_chronicle",
		"title": "시간의 성소",
		"subtitle": "스토리·챌린지 · 오르골 & 첼로·오케스트라",
		"mood": "서사 · 웅장",
		"path": "res://assets/audio/bgm/bgm_temple_chronicle.ogg",
		"fallback_paths": ["res://assets/audio/lobby.ogg"],
		"fallback_track": Track.LOBBY,
		"loop": true,
		"bpm": 88,
		"recommended_context": "스토리·챌린지",
	},
	{
		"id": "sky_colosseum",
		"title": "창공의 결투장",
		"subtitle": "PVP 아레나 · 경쾌한 피아노 & 브라스",
		"mood": "경쾌 · 열혈",
		"path": "res://assets/audio/bgm/bgm_sky_colosseum.ogg",
		"fallback_paths": ["res://assets/audio/battle.ogg", "res://assets/audio/bgm_battle.ogg"],
		"fallback_track": Track.BATTLE,
		"loop": true,
		"bpm": 136,
		"recommended_context": "PVP 대전",
	},
	{
		"id": "crimson_horizon",
		"title": "진홍의 결전",
		"subtitle": "거대 보스·각성 · 스타카토 스트링 & 팀파니",
		"mood": "긴박 · 클라이맥스",
		"path": "res://assets/audio/bgm/bgm_crimson_horizon.ogg",
		"fallback_paths": ["res://assets/audio/awakening.ogg", "res://assets/audio/bgm_awakening.ogg"],
		"fallback_track": Track.AWAKENING,
		"loop": true,
		"bpm": 152,
		"recommended_context": "보스·각성",
	},
]

const VICTORY_BGM_ENTRY: Dictionary = {
	"id": "victory_fanfare",
	"title": "승리의 축포",
	"subtitle": "경기 승리 브라스 & 하프 팡파르",
	"mood": "승리 · 축포",
	"path": "res://assets/audio/bgm/bgm_victory_fanfare.ogg",
	"fallback_paths": ["res://assets/audio/victory.ogg", "res://assets/audio/bgm_victory.ogg"],
	"fallback_track": Track.VICTORY,
	"loop": false,
	"bpm": 132,
	"recommended_context": "승리",
}

const AUTO_TRACK_TO_BGM_ID: Dictionary = {
	Track.LOBBY: "dawn_plaza",
	Track.BATTLE: "sky_colosseum",
	Track.AWAKENING: "crimson_horizon",
	Track.VICTORY: "victory_fanfare",
}

# Backwards-compatible external path map (prioritizes new theme OGGs, then legacy OGGs)
const EXTERNAL_AUDIO_PATHS: Dictionary = {
	Track.LOBBY: ["res://assets/audio/bgm/bgm_dawn_plaza.ogg", "res://assets/audio/lobby.ogg", "res://assets/audio/bgm_lobby.ogg"],
	Track.BATTLE: ["res://assets/audio/bgm/bgm_sky_colosseum.ogg", "res://assets/audio/battle.ogg", "res://assets/audio/bgm_battle.ogg"],
	Track.AWAKENING: ["res://assets/audio/bgm/bgm_crimson_horizon.ogg", "res://assets/audio/awakening.ogg", "res://assets/audio/bgm_awakening.ogg"],
	Track.VICTORY: ["res://assets/audio/bgm/bgm_victory_fanfare.ogg", "res://assets/audio/victory.ogg", "res://assets/audio/bgm_victory.ogg"],
}

static var _shared_procedural_cache: Dictionary = {}
static var _midi_hz_table: PackedFloat32Array = PackedFloat32Array()

var selected_bgm_id: String = "auto"

var _player_a: AudioStreamPlayer
var _player_b: AudioStreamPlayer
var _active_slot: int = 0
var _current_track: Track = Track.NONE
var _active_bgm_id: String = ""
var _volume_db: float = DEFAULT_VOLUME_DB
var _bgm_volume_linear: float = DEFAULT_LINEAR_VOLUME
var _sfx_volume_linear: float = DEFAULT_LINEAR_VOLUME
var _muted: bool = true  # BGM starts off (too loud as a default); players can turn it on in settings
var _sfx_muted: bool = false

var _gain_a: float = 0.0
var _gain_b: float = 0.0
var _start_gain_a: float = 0.0
var _start_gain_b: float = 0.0
var _target_gain_a: float = 0.0
var _target_gain_b: float = 0.0
var _fade_elapsed: float = 0.0
var _fade_duration: float = 0.0
var _fade_active: bool = false
var _stopping: bool = false

var _stream_cache: Dictionary = {}        # Keyed by bgm_id (String)
var _external_flags: Dictionary = {}      # Keyed by Track or bgm_id

var _web_unlocked: bool = false
var _web_needs_resume: bool = false


static func attach(parent: Node) -> BgmManager:
	if parent == null or not is_instance_valid(parent):
		return null
	var existing := parent.get_node_or_null("BgmManager")
	if existing is BgmManager:
		return existing as BgmManager
	var mgr: BgmManager = new()
	mgr.name = "BgmManager"
	parent.add_child(mgr)
	return mgr


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_players()
	load_audio_settings()
	_apply_player_volumes()
	_sync_sfx_globals()


func _ensure_players() -> void:
	if _player_a == null or not is_instance_valid(_player_a):
		_player_a = get_node_or_null("BgmPlayerA") as AudioStreamPlayer
		if _player_a == null:
			_player_a = AudioStreamPlayer.new()
			_player_a.name = "BgmPlayerA"
			_player_a.volume_db = SILENT_DB
			add_child(_player_a)
	if _player_b == null or not is_instance_valid(_player_b):
		_player_b = get_node_or_null("BgmPlayerB") as AudioStreamPlayer
		if _player_b == null:
			_player_b = AudioStreamPlayer.new()
			_player_b.name = "BgmPlayerB"
			_player_b.volume_db = SILENT_DB
			add_child(_player_b)


func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


func _process(delta: float) -> void:
	if not _fade_active:
		return
	_fade_elapsed += delta
	var t := 1.0 if _fade_duration <= 0.0001 else clampf(_fade_elapsed / _fade_duration, 0.0, 1.0)
	var smooth_t := t * t * (3.0 - 2.0 * t)
	_gain_a = lerpf(_start_gain_a, _target_gain_a, smooth_t)
	_gain_b = lerpf(_start_gain_b, _target_gain_b, smooth_t)
	_apply_player_volumes()

	if t >= 1.0:
		_fade_active = false
		_gain_a = _target_gain_a
		_gain_b = _target_gain_b
		_apply_player_volumes()
		if not _is_headless():
			if _gain_a <= 0.0001 and _player_a != null and _player_a.playing:
				_player_a.stop()
			if _gain_b <= 0.0001 and _player_b != null and _player_b.playing:
				_player_b.stop()
		if _stopping:
			_stopping = false


func _input(event: InputEvent) -> void:
	if not OS.has_feature("web") or _is_headless():
		return
	var is_gesture := (
		(event is InputEventKey and (event as InputEventKey).pressed)
		or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed)
		or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed)
	)
	if not is_gesture:
		return
	_web_unlocked = true
	if _web_needs_resume and _current_track != Track.NONE and not _stopping:
		_ensure_players()
		var active_player := _player_a if _active_slot == 0 else _player_b
		if active_player != null and active_player.stream != null and not active_player.playing:
			active_player.play(0.0)
			_apply_player_volumes()
	_web_needs_resume = false


# =============================================================================
# Data-Driven BGM Catalog & Selection API
# =============================================================================

func get_bgm_catalog() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in BGM_CATALOG:
		out.append(entry.duplicate(true))
	return out


func get_bgm_entry(bgm_id: String) -> Dictionary:
	var key := bgm_id.strip_edges().to_lower()
	if key == str(VICTORY_BGM_ENTRY["id"]):
		return VICTORY_BGM_ENTRY.duplicate(true)
	for entry in BGM_CATALOG:
		if str(entry.get("id", "")) == key:
			return entry.duplicate(true)
	return {}


func _is_valid_selectable_id(bgm_id: String) -> bool:
	if bgm_id == "auto":
		return true
	for entry in BGM_CATALOG:
		if str(entry.get("id", "")) == bgm_id:
			return true
	return false


func get_selected_bgm_id() -> String:
	return selected_bgm_id


func get_active_bgm_id() -> String:
	return _active_bgm_id


func select_bgm_by_id(bgm_id: String, crossfade_sec: float = 0.40, save_now: bool = true) -> bool:
	var clean := bgm_id.strip_edges().to_lower()
	if clean.is_empty():
		clean = "auto"
	if not _is_valid_selectable_id(clean):
		push_warning("BgmManager: Unknown selectable BGM id '%s'" % bgm_id)
		return false

	selected_bgm_id = clean
	if save_now:
		save_audio_settings()

	var target_track := _current_track
	if target_track == Track.NONE or target_track == Track.VICTORY:
		target_track = Track.LOBBY

	var target_bgm_id: String
	if clean == "auto":
		target_bgm_id = _resolve_auto_bgm_id(target_track)
	else:
		target_bgm_id = clean

	_start_bgm_id(target_bgm_id, target_track, crossfade_sec, false)
	bgm_selection_changed.emit(selected_bgm_id, _active_bgm_id)
	return true


func play_track(track: Track, crossfade_sec: float = 0.45, force_restart: bool = false) -> void:
	if track == Track.NONE:
		stop_bgm(crossfade_sec)
		return

	var target_bgm_id := _resolve_bgm_id_for_track(track)
	_start_bgm_id(target_bgm_id, track, crossfade_sec, force_restart)


func play_track_name(track_name: String, crossfade_sec: float = 0.45, force_restart: bool = false) -> void:
	var raw := track_name.strip_edges()
	var lower := raw.to_lower()
	if lower == "victory_fanfare":
		play_track(Track.VICTORY, crossfade_sec, force_restart)
		return
	if _is_valid_selectable_id(lower) and lower != "auto":
		var entry := get_bgm_entry(lower)
		var fallback_t: Track = int(entry.get("fallback_track", Track.BATTLE)) as Track
		_start_bgm_id(lower, fallback_t, crossfade_sec, force_restart)
		return

	var key := raw.to_upper()
	match key:
		"LOBBY", "HQ", "HQ_TRAINING", "TRAINING", "MENU":
			play_track(Track.LOBBY, crossfade_sec, force_restart)
		"STORY", "CHALLENGE", "PVE", "TEMPLE", "CHRONICLE":
			var target_id := "temple_chronicle" if selected_bgm_id == "auto" else selected_bgm_id
			_start_bgm_id(target_id, Track.BATTLE, crossfade_sec, force_restart)
		"BATTLE", "FIGHT", "DUEL", "MATCH", "COMBAT", "PVP":
			play_track(Track.BATTLE, crossfade_sec, force_restart)
		"AWAKENING", "AWAKE", "CLIMAX", "OVERDRIVE", "BOSS":
			play_track(Track.AWAKENING, crossfade_sec, force_restart)
		"VICTORY", "WIN", "KO", "RESULT", "FANFARE":
			play_track(Track.VICTORY, crossfade_sec, force_restart)
		"NONE", "STOP", "":
			stop_bgm(crossfade_sec)
		_:
			push_warning("BgmManager: Unknown track name '%s'" % track_name)


func _start_bgm_id(target_bgm_id: String, logical_track: Track, crossfade_sec: float, force_restart: bool) -> void:
	_ensure_players()
	if target_bgm_id.is_empty():
		return

	if target_bgm_id == _active_bgm_id and not force_restart and not _stopping:
		_current_track = logical_track
		if OS.has_feature("web") and not _is_headless():
			var cur_player := _player_a if _active_slot == 0 else _player_b
			if cur_player != null and not cur_player.playing and logical_track != Track.VICTORY:
				if _web_unlocked:
					cur_player.play(0.0)
				else:
					_web_needs_resume = true
		return

	var stream := _get_or_build_stream_by_id(target_bgm_id)
	if stream == null:
		return

	var next_slot := 1 - _active_slot
	var next_player := _player_a if next_slot == 0 else _player_b
	var prev_player := _player_a if _active_slot == 0 else _player_b

	next_player.stream = stream
	_active_slot = next_slot
	_current_track = logical_track
	_active_bgm_id = target_bgm_id
	_stopping = false

	var fade := maxf(crossfade_sec, 0.0)
	if fade <= 0.001:
		_gain_a = 1.0 if next_slot == 0 else 0.0
		_gain_b = 1.0 if next_slot == 1 else 0.0
		_target_gain_a = _gain_a
		_target_gain_b = _gain_b
		_fade_active = false
		_apply_player_volumes()
		if not _is_headless():
			if prev_player != null and prev_player.playing:
				prev_player.stop()
			next_player.play(0.0)
	else:
		_start_gain_a = _gain_a
		_start_gain_b = _gain_b
		if next_slot == 0:
			_start_gain_a = 0.0
			_gain_a = 0.0
			_target_gain_a = 1.0
			_target_gain_b = 0.0
		else:
			_start_gain_b = 0.0
			_gain_b = 0.0
			_target_gain_a = 0.0
			_target_gain_b = 1.0
		_fade_elapsed = 0.0
		_fade_duration = fade
		_fade_active = true
		_apply_player_volumes()
		if not _is_headless():
			next_player.play(0.0)

	if OS.has_feature("web") and not _is_headless() and not _web_unlocked:
		_web_needs_resume = true

	var is_ext := is_bgm_id_external(target_bgm_id)
	_external_flags[logical_track] = is_ext
	track_changed.emit(logical_track, is_ext)


func stop_bgm(fade_sec: float = 0.35) -> void:
	_ensure_players()
	var had_track := (_current_track != Track.NONE or not _active_bgm_id.is_empty())
	_current_track = Track.NONE
	_active_bgm_id = ""
	_web_needs_resume = false

	var fade := maxf(fade_sec, 0.0)
	if fade <= 0.001:
		_gain_a = 0.0
		_gain_b = 0.0
		_target_gain_a = 0.0
		_target_gain_b = 0.0
		_fade_active = false
		_stopping = false
		_apply_player_volumes()
		if not _is_headless():
			if _player_a != null and _player_a.playing:
				_player_a.stop()
			if _player_b != null and _player_b.playing:
				_player_b.stop()
	else:
		_start_gain_a = _gain_a
		_start_gain_b = _gain_b
		_target_gain_a = 0.0
		_target_gain_b = 0.0
		_fade_elapsed = 0.0
		_fade_duration = fade
		_fade_active = true
		_stopping = true

	if had_track:
		track_changed.emit(Track.NONE, false)


# =============================================================================
# Volume, Mute & Persistence API
# =============================================================================

func set_volume_db(vol_db: float) -> void:
	_volume_db = clampf(vol_db, -60.0, 6.0)
	_apply_player_volumes()


func get_volume_db() -> float:
	return _volume_db


func set_bgm_volume_linear(vol: float, save_now: bool = false) -> void:
	_bgm_volume_linear = clampf(vol, 0.0, 1.0)
	_apply_player_volumes()
	if save_now:
		save_audio_settings()


func get_bgm_volume_linear() -> float:
	return _bgm_volume_linear


func set_sfx_volume_linear(vol: float, save_now: bool = false) -> void:
	_sfx_volume_linear = clampf(vol, 0.0, 1.0)
	_sync_sfx_globals()
	if save_now:
		save_audio_settings()


func get_sfx_volume_linear() -> float:
	return _sfx_volume_linear


func set_muted(muted: bool, save_now: bool = false) -> void:
	_muted = muted
	_apply_player_volumes()
	if save_now:
		save_audio_settings()


func is_muted() -> bool:
	return _muted


func set_sfx_muted(muted: bool, save_now: bool = false) -> void:
	_sfx_muted = muted
	_sync_sfx_globals()
	if save_now:
		save_audio_settings()


func is_sfx_muted() -> bool:
	return _sfx_muted


func get_settings_path() -> String:
	return SETTINGS_PATH_HEADLESS if _is_headless() else SETTINGS_PATH


func save_audio_settings() -> bool:
	var payload := {
		"schema_version": SETTINGS_SCHEMA_VERSION,
		"selected_bgm_id": selected_bgm_id,
		"bgm_volume_linear": _bgm_volume_linear,
		"sfx_volume_linear": _sfx_volume_linear,
		"bgm_muted": _muted,
		"sfx_muted": _sfx_muted,
	}
	var path := get_settings_path()
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


func load_audio_settings() -> bool:
	var path := get_settings_path()
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var text := file.get_as_text()
	file.close()
	if text.strip_edges().is_empty():
		return false
	var parsed = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return false
	var data: Dictionary = parsed

	var saved_id := str(data.get("selected_bgm_id", "auto")).strip_edges().to_lower()
	selected_bgm_id = saved_id if _is_valid_selectable_id(saved_id) else "auto"
	_bgm_volume_linear = clampf(float(data.get("bgm_volume_linear", DEFAULT_LINEAR_VOLUME)), 0.0, 1.0)
	_sfx_volume_linear = clampf(float(data.get("sfx_volume_linear", DEFAULT_LINEAR_VOLUME)), 0.0, 1.0)
	_muted = bool(data.get("bgm_muted", true))
	_sfx_muted = bool(data.get("sfx_muted", false))

	_apply_player_volumes()
	_sync_sfx_globals()
	return true


func _sync_sfx_globals() -> void:
	SfxHelper.set_master_volume_linear(_sfx_volume_linear)
	SfxHelper.set_muted(_sfx_muted)


func get_current_track() -> Track:
	return _current_track


func is_bgm_id_external(bgm_id: String) -> bool:
	var key := bgm_id.strip_edges().to_lower()
	if key.is_empty():
		return false
	if _external_flags.has(key):
		return bool(_external_flags[key])
	var entry := get_bgm_entry(key)
	if entry.is_empty():
		return false
	var paths := _collect_paths_for_entry(entry)
	for path in paths:
		if _external_path_available(path):
			return true
	return false


func is_using_external_audio(track: Track) -> bool:
	if track == Track.NONE:
		return false
	if _external_flags.has(track):
		return bool(_external_flags[track])
	var bgm_id := _resolve_bgm_id_for_track(track)
	if not bgm_id.is_empty() and is_bgm_id_external(bgm_id):
		return true
	var paths: Array = EXTERNAL_AUDIO_PATHS.get(track, [])
	for raw_path in paths:
		if _external_path_available(str(raw_path)):
			return true
	return false


func prewarm(tracks: Array = []) -> void:
	if tracks.is_empty():
		for entry in BGM_CATALOG:
			_get_or_build_stream_by_id(str(entry["id"]))
		_get_or_build_stream_by_id(str(VICTORY_BGM_ENTRY["id"]))
		return

	for item in tracks:
		if item is int:
			var t := item as Track
			if t != Track.NONE:
				_get_or_build_stream_by_id(_resolve_auto_bgm_id(t))
		elif item is String:
			var s := (item as String).strip_edges().to_lower()
			if not get_bgm_entry(s).is_empty():
				_get_or_build_stream_by_id(s)
			else:
				var parsed := _parse_track_name(item as String)
				if parsed != Track.NONE:
					_get_or_build_stream_by_id(_resolve_auto_bgm_id(parsed))


func build_procedural_stream(track: Track) -> AudioStreamWAV:
	match track:
		Track.LOBBY:
			return _synth_lobby_track()
		Track.BATTLE:
			return _synth_battle_track()
		Track.AWAKENING:
			return _synth_awakening_track()
		Track.VICTORY:
			return _synth_victory_track()
		_:
			return null


func _apply_player_volumes() -> void:
	if _player_a != null and is_instance_valid(_player_a):
		_player_a.volume_db = _gain_to_db(_gain_a)
	if _player_b != null and is_instance_valid(_player_b):
		_player_b.volume_db = _gain_to_db(_gain_b)


func _gain_to_db(gain: float) -> float:
	var eff := gain * _bgm_volume_linear
	if _muted or eff <= 0.0005:
		return SILENT_DB
	return clampf(_volume_db + linear_to_db(eff), SILENT_DB, 6.0)


func _parse_track_name(track_name: String) -> Track:
	match track_name.strip_edges().to_upper():
		"LOBBY", "HQ", "HQ_TRAINING", "TRAINING", "MENU":
			return Track.LOBBY
		"BATTLE", "FIGHT", "DUEL", "MATCH", "COMBAT", "STORY", "CHALLENGE", "PVE":
			return Track.BATTLE
		"AWAKENING", "AWAKE", "CLIMAX", "OVERDRIVE", "BOSS":
			return Track.AWAKENING
		"VICTORY", "WIN", "KO", "RESULT", "FANFARE":
			return Track.VICTORY
		_:
			return Track.NONE


func _resolve_auto_bgm_id(track: Track) -> String:
	return str(AUTO_TRACK_TO_BGM_ID.get(track, ""))


func _resolve_bgm_id_for_track(track: Track) -> String:
	if track == Track.NONE:
		return ""
	# Victory fanfare ALWAYS plays normally regardless of user BGM lock
	if track == Track.VICTORY:
		return str(VICTORY_BGM_ENTRY["id"])
	if selected_bgm_id != "auto" and _is_valid_selectable_id(selected_bgm_id):
		return selected_bgm_id
	return _resolve_auto_bgm_id(track)


func _collect_paths_for_entry(entry: Dictionary) -> Array[String]:
	var paths: Array[String] = []
	var primary := str(entry.get("path", ""))
	if not primary.is_empty():
		paths.append(primary)
	var fallbacks: Array = entry.get("fallback_paths", [])
	for fp in fallbacks:
		var s := str(fp)
		if not s.is_empty() and not (s in paths):
			paths.append(s)
	return paths


func _external_path_available(path: String) -> bool:
	if path.is_empty():
		return false
	if ResourceLoader.exists(path):
		return true
	if not OS.has_feature("web") and path.ends_with(".ogg"):
		var abs_path := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_path):
			return true
	return false


func _load_external_stream_from_paths(paths: Array[String], should_loop: bool) -> AudioStream:
	for path in paths:
		var stream: AudioStream = null
		if ResourceLoader.exists(path):
			var res := ResourceLoader.load(path)
			if res is AudioStream:
				stream = res as AudioStream
		elif not OS.has_feature("web") and path.ends_with(".ogg"):
			var abs_path := ProjectSettings.globalize_path(path)
			if FileAccess.file_exists(abs_path):
				stream = AudioStreamOggVorbis.load_from_file(abs_path)
		if stream != null:
			if stream is AudioStreamOggVorbis:
				(stream as AudioStreamOggVorbis).loop = should_loop
			elif stream is AudioStreamWAV:
				var wav := stream as AudioStreamWAV
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD if should_loop else AudioStreamWAV.LOOP_DISABLED
			elif "loop" in stream:
				stream.set("loop", should_loop)
			return stream
	return null


func _get_or_build_stream_by_id(bgm_id: String) -> AudioStream:
	var key := bgm_id.strip_edges().to_lower()
	if key.is_empty():
		return null
	if _stream_cache.has(key):
		return _stream_cache[key] as AudioStream

	var entry := get_bgm_entry(key)
	var should_loop := bool(entry.get("loop", key != "victory_fanfare"))
	var fallback_track: Track = int(entry.get("fallback_track", Track.LOBBY)) as Track
	var paths := _collect_paths_for_entry(entry)

	var ext := _load_external_stream_from_paths(paths, should_loop)
	if ext != null:
		_stream_cache[key] = ext
		_external_flags[key] = true
		return ext

	var wav: AudioStreamWAV
	if _shared_procedural_cache.has(fallback_track):
		wav = _shared_procedural_cache[fallback_track] as AudioStreamWAV
	else:
		wav = build_procedural_stream(fallback_track)
		if wav != null:
			_shared_procedural_cache[fallback_track] = wav

	if wav != null:
		_stream_cache[key] = wav
		_external_flags[key] = false
	return wav


func _get_or_build_stream(track: Track) -> AudioStream:
	if track == Track.NONE:
		return null
	return _get_or_build_stream_by_id(_resolve_bgm_id_for_track(track))


# =============================================================================
# Procedural Arcade Synthesizer (WebGL2-Optimized 16-bit Mono 22050 Hz WAV)
# =============================================================================

static func _ensure_midi_table() -> void:
	if _midi_hz_table.size() == 128:
		return
	_midi_hz_table.resize(128)
	for m in 128:
		_midi_hz_table[m] = 440.0 * pow(2.0, (float(m) - 69.0) / 12.0)


static func _midi_inc(midi_note: int) -> float:
	if midi_note < 0 or midi_note >= 128:
		return 0.0
	return _midi_hz_table[midi_note] / float(SAMPLE_RATE)


static func _make_wav(data: PackedByteArray, sample_count: int, should_loop: bool) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	if should_loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = sample_count
	else:
		wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
		wav.loop_begin = 0
		wav.loop_end = 0
	return wav


# Core step-sequenced arcade synthesizer shared by all 4 tracks.
# Uses pure phase-accumulator algebraic oscillators and multiplicative decay
# envelopes so inner loops execute with zero allocations and zero trig calls.
static func _render_sequence(cfg: Dictionary) -> AudioStreamWAV:
	_ensure_midi_table()

	var bpm: float = float(cfg["bpm"])
	var total_steps: int = int(cfg["steps"])
	var should_loop: bool = bool(cfg["loop"])
	var lead_notes: PackedInt32Array = cfg["lead"]
	var bass_notes: PackedInt32Array = cfg["bass"]
	var arp_notes: PackedInt32Array = cfg["arp"]
	var chord_roots: PackedInt32Array = cfg["chord_a"]
	var chord_mids: PackedInt32Array = cfg["chord_b"]
	var chord_tops: PackedInt32Array = cfg["chord_c"]
	var kick_pat: PackedInt32Array = cfg["kick"]
	var snare_pat: PackedInt32Array = cfg["snare"]
	var hat_pat: PackedInt32Array = cfg["hat"]
	var crash_pat: PackedInt32Array = cfg["crash"]

	var lead_duty: float = float(cfg.get("lead_duty", 0.25))
	var lead_saw_mix: float = float(cfg.get("lead_saw_mix", 0.35))
	var lead_detune: float = float(cfg.get("lead_detune", 1.004))
	var lead_gain: float = float(cfg.get("lead_gain", 0.30))
	var lead_decay_step: float = float(cfg.get("lead_decay", 0.99972))
	var lead_sustain_floor: float = float(cfg.get("lead_sustain", 0.45))

	var bass_saw_mix: float = float(cfg.get("bass_saw_mix", 0.45))
	var bass_gain: float = float(cfg.get("bass_gain", 0.34))
	var bass_decay_step: float = float(cfg.get("bass_decay", 0.99945))

	var arp_gain: float = float(cfg.get("arp_gain", 0.16))
	var arp_decay_step: float = float(cfg.get("arp_decay", 0.9988))
	var arp_duty: float = float(cfg.get("arp_duty", 0.22))

	var chord_gain: float = float(cfg.get("chord_gain", 0.17))
	var chord_decay_step: float = float(cfg.get("chord_decay", 0.99925))

	var kick_gain: float = float(cfg.get("kick_gain", 0.48))
	var snare_gain: float = float(cfg.get("snare_gain", 0.28))
	var hat_gain: float = float(cfg.get("hat_gain", 0.12))
	var crash_gain: float = float(cfg.get("crash_gain", 0.18))
	var master_drive: float = float(cfg.get("drive", 1.15))
	var end_fade_samples: int = int(cfg.get("end_fade_samples", 0))
	var vibrato_depth: float = float(cfg.get("vibrato_depth", 0.0))

	var samples_per_step := int(round(float(SAMPLE_RATE) * (60.0 / bpm) * 0.25))
	var total_samples := samples_per_step * total_steps
	var data := PackedByteArray()
	data.resize(total_samples * 2)

	# Voice state
	var lead_p1 := 0.0
	var lead_p2 := 0.0
	var lead_inc := 0.0
	var lead_inc2 := 0.0
	var lead_env := 0.0
	var lead_active := false

	var bass_p := 0.0
	var bass_inc := 0.0
	var bass_env := 0.0
	var bass_lp := 0.0

	var arp_p := 0.0
	var arp_inc := 0.0
	var arp_env := 0.0

	var ch_p1 := 0.0
	var ch_p2 := 0.0
	var ch_p3 := 0.0
	var ch_inc1 := 0.0
	var ch_inc2 := 0.0
	var ch_inc3 := 0.0
	var ch_env := 0.0
	var ch_lp := 0.0

	var kick_p := 0.0
	var kick_inc := 0.0
	var kick_env := 0.0

	var snare_p := 0.0
	var snare_env := 0.0
	var snare_tone_env := 0.0

	var hat_env := 0.0
	var hat_decay := 0.9965
	var crash_env := 0.0

	var vib_p := 0.0
	var vib_inc := 5.8 / float(SAMPLE_RATE)
	var noise_state: int = int(cfg.get("seed", 133791))
	var prev_noise := 0.0
	var master_lp := 0.0

	var sample_idx := 0
	var edge_fade := 64
	var inv_edge_fade := 1.0 / float(edge_fade)
	var end_fade_start := total_samples - end_fade_samples
	var inv_end_fade := 1.0 / float(maxi(end_fade_samples, 1))
	var loop_fade_start := total_samples - edge_fade
	var has_vib := vibrato_depth > 0.0
	var lead_pulse_mix := 1.0 - lead_saw_mix
	var bass_tri_mix := 1.0 - bass_saw_mix
	var kick_min_inc := 44.0 / float(SAMPLE_RATE)
	var snare_inc := 198.0 / float(SAMPLE_RATE)
	var atk_len := 44
	var inv_atk := 1.0 / float(atk_len)

	for step in total_steps:
		# --- Lead trigger ---
		var ln: int = lead_notes[step]
		var do_lead_atk := false
		if ln >= 0:
			lead_inc = _midi_inc(ln)
			lead_inc2 = lead_inc * lead_detune
			lead_env = 1.0
			lead_active = true
			do_lead_atk = true
		elif ln == -1:
			lead_active = false

		# --- Bass trigger ---
		var bn: int = bass_notes[step]
		if bn >= 0:
			bass_inc = _midi_inc(bn)
			bass_env = 1.0
		elif bn == -1:
			bass_env *= 0.25

		# --- Arp trigger ---
		if arp_notes.size() > 0:
			var an: int = arp_notes[step]
			if an >= 0:
				arp_inc = _midi_inc(an)
				arp_env = 1.0
			elif an == -1:
				arp_env *= 0.2

		# --- Chord stab trigger ---
		if chord_roots.size() > 0:
			var ca: int = chord_roots[step]
			if ca >= 0:
				ch_inc1 = _midi_inc(ca)
				ch_inc2 = _midi_inc(chord_mids[step])
				ch_inc3 = _midi_inc(chord_tops[step])
				ch_env = 1.0
			elif ca == -1:
				ch_env *= 0.35

		# --- Drum triggers ---
		if kick_pat[step] > 0:
			kick_p = 0.0
			kick_inc = 152.0 / float(SAMPLE_RATE)
			kick_env = 1.0 if kick_pat[step] >= 2 else 0.78

		if snare_pat[step] > 0:
			snare_p = 0.0
			snare_env = 1.0 if snare_pat[step] >= 2 else 0.55
			snare_tone_env = snare_env

		var hv: int = hat_pat[step]
		if hv > 0:
			if hv == 2:
				hat_env = 0.95
				hat_decay = 0.99915
			else:
				hat_env = 0.72
				hat_decay = 0.9958

		if crash_pat[step] > 0:
			crash_env = 1.0

		for j in samples_per_step:
			var mix := 0.0

			# Fast deterministic noise + high-pass noise for cymbals/snare
			noise_state = (noise_state * 1664525 + 1013904223) & 0x7FFFFFFF
			var nz := float(noise_state) * 9.313225746e-10 - 1.0
			var hp_nz := nz - prev_noise * 0.78
			prev_noise = nz

			# 1. Lead voice (pulse + detuned saw)
			if lead_env > 0.002:
				var inc1 := lead_inc
				var inc2 := lead_inc2
				if has_vib:
					vib_p += vib_inc
					if vib_p >= 1.0:
						vib_p -= 1.0
					var vx := vib_p * 2.0 - 1.0
					var vs := 4.0 * vx * (1.0 - absf(vx))
					var vm := 1.0 + vs * vibrato_depth
					inc1 *= vm
					inc2 *= vm
				lead_p1 += inc1
				if lead_p1 >= 1.0:
					lead_p1 -= 1.0
				lead_p2 += inc2
				if lead_p2 >= 1.0:
					lead_p2 -= 1.0
				var pulse := 1.0 if lead_p1 < lead_duty else -1.0
				var saw := lead_p2 * 2.0 - 1.0
				var atk := float(j) * inv_atk if (do_lead_atk and j < atk_len) else 1.0
				mix += (pulse * lead_pulse_mix + saw * lead_saw_mix) * lead_env * atk * lead_gain
				if lead_active:
					if lead_env > lead_sustain_floor:
						lead_env *= lead_decay_step
				else:
					lead_env *= 0.9945

			# 2. Bass voice (punchy low-passed triangle + saw)
			if bass_env > 0.002:
				bass_p += bass_inc
				if bass_p >= 1.0:
					bass_p -= 1.0
				var tri := (4.0 * bass_p - 1.0) if bass_p < 0.5 else (3.0 - 4.0 * bass_p)
				var bsaw := bass_p * 2.0 - 1.0
				var braw := tri * bass_tri_mix + bsaw * bass_saw_mix
				bass_lp += (braw - bass_lp) * 0.24
				mix += bass_lp * bass_env * bass_gain
				bass_env *= bass_decay_step

			# 3. Synth Arpeggio voice
			if arp_env > 0.002:
				arp_p += arp_inc
				if arp_p >= 1.0:
					arp_p -= 1.0
				var aw := 1.0 if arp_p < arp_duty else -1.0
				mix += aw * arp_env * arp_gain
				arp_env *= arp_decay_step

			# 4. Warm filtered 3-note Chord Stab
			if ch_env > 0.002:
				ch_p1 += ch_inc1
				if ch_p1 >= 1.0:
					ch_p1 -= 1.0
				ch_p2 += ch_inc2
				if ch_p2 >= 1.0:
					ch_p2 -= 1.0
				ch_p3 += ch_inc3
				if ch_p3 >= 1.0:
					ch_p3 -= 1.0
				var craw := ((ch_p1 * 2.0 - 1.0) + (ch_p2 * 2.0 - 1.0) + (ch_p3 * 2.0 - 1.0)) * 0.3333
				ch_lp += (craw - ch_lp) * 0.28
				mix += ch_lp * ch_env * chord_gain
				ch_env *= chord_decay_step

			# 5. Kick drum (fast parabolic-sine pitch drop)
			if kick_env > 0.003:
				kick_p += kick_inc
				if kick_p >= 1.0:
					kick_p -= 1.0
				var kx := kick_p * 2.0 - 1.0
				var ks := 4.0 * kx * (1.0 - absf(kx))
				mix += ks * kick_env * kick_gain
				kick_inc *= 0.9986
				if kick_inc < kick_min_inc:
					kick_inc = kick_min_inc
				kick_env *= 0.9989

			# 6. Snare drum (punchy mid tone + snappy HP noise)
			if snare_env > 0.003:
				snare_p += snare_inc
				if snare_p >= 1.0:
					snare_p -= 1.0
				var sx := snare_p * 2.0 - 1.0
				var st := 4.0 * sx * (1.0 - absf(sx))
				mix += (hp_nz * 0.72 * snare_env + st * 0.45 * snare_tone_env) * snare_gain
				snare_env *= 0.9987
				snare_tone_env *= 0.9972

			# 7. Hi-hat
			if hat_env > 0.003:
				mix += hp_nz * hat_env * hat_gain
				hat_env *= hat_decay

			# 8. Crash cymbal
			if crash_env > 0.003:
				mix += hp_nz * crash_env * crash_gain
				crash_env *= 0.99968

			# Gentle master high-shelf smoothing + cubic soft-clip headroom (~0.85 ceiling)
			master_lp += (mix - master_lp) * 0.68
			var driven := master_lp * master_drive
			if driven > 1.5:
				driven = 1.5
			elif driven < -1.5:
				driven = -1.5
			var soft := (driven - (driven * driven * driven) * 0.14814815) * 0.85

			# Loop boundary de-click & optional one-shot tail fade-out
			if sample_idx < edge_fade:
				soft *= float(sample_idx) * inv_edge_fade
			elif end_fade_samples > 0 and sample_idx >= end_fade_start:
				var rem := float(total_samples - 1 - sample_idx) * inv_end_fade
				soft *= rem * rem
			elif should_loop and sample_idx >= loop_fade_start:
				soft *= float(total_samples - 1 - sample_idx) * inv_edge_fade

			var s := int(soft * 32767.0)
			var bi := sample_idx * 2
			data[bi] = s & 0xFF
			data[bi + 1] = (s >> 8) & 0xFF
			sample_idx += 1

	return _make_wav(data, total_samples, should_loop)


# -----------------------------------------------------------------------------
# Track 1: LOBBY — Bright Bouncy GetAmped Arcade Funk-Pop (128 BPM, C Major)
# -----------------------------------------------------------------------------
static func _synth_lobby_track() -> AudioStreamWAV:
	# 4 bars (64 steps): Cmaj7 -> Am7 -> Fmaj7 -> G7
	var lead := PackedInt32Array([
		# Bar 1 (C Major)
		79, -1, 76, 72, -1, 74, 76, 79, 81, -2, 79, 76, -1, 74, 72, -1,
		# Bar 2 (A Minor 7)
		76, -1, 72, 69, -1, 72, 74, 76, 79, -2, 76, 74, -1, 72, 69, -1,
		# Bar 3 (F Major 7)
		81, -1, 77, 72, -1, 74, 77, 81, 79, -2, 77, 76, -1, 74, 72, -1,
		# Bar 4 (G7 -> Lift back to C)
		74, -1, 79, 77, 76, -1, 74, 71, 72, 74, 76, 79, 83, -2, 79, -1,
	])

	var bass := PackedInt32Array([
		# Bar 1 (C)
		36, -1, 48, 36, -1, 36, 43, -1, 36, -1, 48, 36, 43, -1, 45, 47,
		# Bar 2 (Am)
		33, -1, 45, 33, -1, 33, 40, -1, 33, -1, 45, 33, 40, -1, 41, 43,
		# Bar 3 (F)
		41, -1, 53, 41, -1, 41, 48, -1, 41, -1, 53, 41, 48, -1, 45, 43,
		# Bar 4 (G)
		43, -1, 55, 43, -1, 43, 50, -1, 43, 45, 47, 50, 43, -1, 47, 50,
	])

	var arp := PackedInt32Array([
		72, 76, 79, 83, 72, 76, 79, 83, 72, 76, 79, 84, 79, 76, 72, -1,
		69, 72, 76, 79, 69, 72, 76, 79, 69, 72, 76, 81, 76, 72, 69, -1,
		65, 69, 72, 76, 65, 69, 72, 76, 65, 69, 72, 77, 72, 69, 65, -1,
		67, 71, 74, 77, 67, 71, 74, 79, 71, 74, 77, 79, 83, 79, 74, -1,
	])

	# Crisp off-beat funky chord stabs (steps 2, 6, 10, 14)
	var ch_a := PackedInt32Array()
	var ch_b := PackedInt32Array()
	var ch_c := PackedInt32Array()
	ch_a.resize(64)
	ch_b.resize(64)
	ch_c.resize(64)
	var bar_chords := [
		[64, 67, 71], # Cmaj7
		[64, 67, 72], # Am7
		[65, 69, 72], # Fmaj7
		[65, 67, 71], # G7
	]
	for s in 64:
		var bar := s >> 4
		var beat_sub := s & 15
		if beat_sub == 2 or beat_sub == 6 or beat_sub == 10 or beat_sub == 14:
			var tri: Array = bar_chords[bar]
			ch_a[s] = int(tri[0])
			ch_b[s] = int(tri[1])
			ch_c[s] = int(tri[2])
		else:
			ch_a[s] = -1
			ch_b[s] = -1
			ch_c[s] = -1

	var kick := PackedInt32Array()
	var snare := PackedInt32Array()
	var hat := PackedInt32Array()
	var crash := PackedInt32Array()
	kick.resize(64)
	snare.resize(64)
	hat.resize(64)
	crash.resize(64)
	for s in 64:
		var b := s & 15
		kick[s] = 2 if (b == 0 or b == 4 or b == 8 or b == 12) else (1 if b == 10 else 0)
		snare[s] = 2 if (b == 4 or b == 12) else (1 if (s == 62 or s == 63) else 0)
		hat[s] = 2 if (b == 2 or b == 6 or b == 10 or b == 14) else (1 if (b & 1) == 1 else 0)
		crash[s] = 1 if s == 0 else 0

	return _render_sequence({
		"bpm": 128.0,
		"steps": 64,
		"loop": true,
		"lead": lead,
		"bass": bass,
		"arp": arp,
		"chord_a": ch_a,
		"chord_b": ch_b,
		"chord_c": ch_c,
		"kick": kick,
		"snare": snare,
		"hat": hat,
		"crash": crash,
		"lead_duty": 0.25,
		"lead_saw_mix": 0.25,
		"lead_detune": 1.003,
		"lead_gain": 0.28,
		"lead_decay": 0.99945,
		"lead_sustain": 0.42,
		"bass_saw_mix": 0.35,
		"bass_gain": 0.34,
		"bass_decay": 0.99935,
		"arp_gain": 0.10,
		"arp_decay": 0.9985,
		"arp_duty": 0.20,
		"chord_gain": 0.18,
		"chord_decay": 0.9989,
		"kick_gain": 0.46,
		"snare_gain": 0.24,
		"hat_gain": 0.11,
		"crash_gain": 0.14,
		"drive": 1.12,
		"vibrato_depth": 0.0025,
		"seed": 102801,
	})


# -----------------------------------------------------------------------------
# Track 2: BATTLE — Aggressive Fighting-Game Electro-Rock (150 BPM, D Minor)
# -----------------------------------------------------------------------------
static func _synth_battle_track() -> AudioStreamWAV:
	# 4 bars (64 steps): Dm -> Bb -> C -> A7
	var lead := PackedInt32Array([
		# Bar 1 (Dm call)
		74, -2, 77, 76, 74, -1, 69, 72, 74, -2, 79, 77, 76, -2, 72, -1,
		# Bar 2 (Bb response)
		77, -2, 74, 70, 77, -1, 74, 77, 79, -2, 77, 74, 72, -2, -1, -1,
		# Bar 3 (C rising push)
		76, -2, 79, 77, 76, -1, 72, 74, 76, -2, 81, 79, 77, -2, 76, 74,
		# Bar 4 (A7 fierce turnaround)
		73, -2, 76, 79, 81, -1, 79, 76, 77, 76, 74, 73, 69, -1, 73, 76,
	])

	var bass := PackedInt32Array([
		# Bar 1 (D2/D3)
		38, 38, 50, 38, 38, 50, 38, 41, 38, 38, 50, 38, 45, 43, 41, 40,
		# Bar 2 (Bb1/Bb2)
		34, 34, 46, 34, 34, 46, 34, 38, 34, 34, 46, 34, 41, 38, 36, 34,
		# Bar 3 (C2/C3)
		36, 36, 48, 36, 36, 48, 36, 40, 36, 36, 48, 36, 43, 40, 38, 36,
		# Bar 4 (A1/A2)
		33, 33, 45, 33, 33, 45, 33, 37, 33, 37, 40, 45, 43, 40, 37, 33,
	])

	var arp := PackedInt32Array([
		62, 65, 69, 74, 62, 65, 69, 74, 62, 65, 69, 74, 69, 65, 62, 69,
		58, 62, 65, 70, 58, 62, 65, 70, 58, 62, 65, 70, 65, 62, 58, 65,
		60, 64, 67, 72, 60, 64, 67, 72, 60, 64, 67, 72, 67, 64, 60, 67,
		57, 61, 64, 69, 57, 61, 64, 69, 61, 64, 67, 73, 69, 64, 61, 57,
	])

	# Power-chord rhythm guitar chug on syncopated accents (0, 3, 6, 8, 11, 14)
	var ch_a := PackedInt32Array()
	var ch_b := PackedInt32Array()
	var ch_c := PackedInt32Array()
	ch_a.resize(64)
	ch_b.resize(64)
	ch_c.resize(64)
	var power_chords := [
		[50, 57, 62], # D5
		[46, 53, 58], # Bb5
		[48, 55, 60], # C5
		[45, 52, 57], # A5
	]
	for s in 64:
		var bar := s >> 4
		var b := s & 15
		if b == 0 or b == 3 or b == 6 or b == 8 or b == 11 or b == 14:
			var pc: Array = power_chords[bar]
			ch_a[s] = int(pc[0])
			ch_b[s] = int(pc[1])
			ch_c[s] = int(pc[2])
		else:
			ch_a[s] = -1
			ch_b[s] = -1
			ch_c[s] = -1

	var kick := PackedInt32Array()
	var snare := PackedInt32Array()
	var hat := PackedInt32Array()
	var crash := PackedInt32Array()
	kick.resize(64)
	snare.resize(64)
	hat.resize(64)
	crash.resize(64)
	for s in 64:
		var b := s & 15
		kick[s] = 2 if (b == 0 or b == 6 or b == 8 or b == 10) else (1 if (b == 3 or b == 14) else 0)
		snare[s] = 2 if (b == 4 or b == 12) else (1 if (s >= 60 and (b == 13 or b == 14 or b == 15)) else 0)
		hat[s] = 2 if (b == 2 or b == 10) else 1
		crash[s] = 1 if (s == 0 or s == 32) else 0

	return _render_sequence({
		"bpm": 150.0,
		"steps": 64,
		"loop": true,
		"lead": lead,
		"bass": bass,
		"arp": arp,
		"chord_a": ch_a,
		"chord_b": ch_b,
		"chord_c": ch_c,
		"kick": kick,
		"snare": snare,
		"hat": hat,
		"crash": crash,
		"lead_duty": 0.18,
		"lead_saw_mix": 0.55,
		"lead_detune": 1.006,
		"lead_gain": 0.30,
		"lead_decay": 0.99965,
		"lead_sustain": 0.52,
		"bass_saw_mix": 0.62,
		"bass_gain": 0.35,
		"bass_decay": 0.9994,
		"arp_gain": 0.12,
		"arp_decay": 0.9986,
		"arp_duty": 0.25,
		"chord_gain": 0.20,
		"chord_decay": 0.9991,
		"kick_gain": 0.52,
		"snare_gain": 0.30,
		"hat_gain": 0.11,
		"crash_gain": 0.18,
		"drive": 1.28,
		"vibrato_depth": 0.0035,
		"seed": 205099,
	})


# -----------------------------------------------------------------------------
# Track 3: AWAKENING — Shonen Climax Overdrive (168 BPM, F# Minor -> Major Lift)
# -----------------------------------------------------------------------------
static func _synth_awakening_track() -> AudioStreamWAV:
	# 4 bars (64 steps): F#m -> D -> E -> C#7 heroic climax!
	var lead := PackedInt32Array([
		# Bar 1 (F#m soaring entry)
		78, -2, 81, 80, 78, 76, 73, -2, 78, 80, 81, 83, 85, -2, -2, -1,
		# Bar 2 (D major heroic lift)
		86, -2, 85, 83, 81, -2, 78, 81, 83, -2, 81, 78, 76, -2, -2, -1,
		# Bar 3 (E major overdrive peak)
		80, -2, 83, 81, 80, 78, 76, -2, 80, 81, 83, 85, 88, -2, 86, 85,
		# Bar 4 (C#7 blazing climb back to F#5)
		83, -2, 80, 77, 80, 83, 85, -2, 83, 81, 80, 78, 80, 81, 83, 85,
	])

	var bass := PackedInt32Array([
		# Bar 1 (F#2=42 / F#3=54)
		42, 42, 54, 42, 42, 54, 42, 45, 42, 42, 54, 42, 49, 47, 45, 44,
		# Bar 2 (D2=38 / D3=50)
		38, 38, 50, 38, 38, 50, 38, 42, 38, 38, 50, 38, 45, 42, 40, 38,
		# Bar 3 (E2=40 / E3=52)
		40, 40, 52, 40, 40, 52, 40, 44, 40, 40, 52, 40, 47, 44, 42, 40,
		# Bar 4 (C#2=37 / C#3=49)
		37, 37, 49, 37, 37, 49, 37, 41, 37, 41, 44, 49, 44, 46, 48, 49,
	])

	# Blazing fast 16th-note shimmer arpeggio every single step!
	var arp := PackedInt32Array()
	arp.resize(64)
	var arp_bars := [
		[66, 69, 73, 78], # F#m
		[62, 66, 69, 74], # D
		[64, 68, 71, 76], # E
		[61, 65, 68, 73], # C#7
	]
	for s in 64:
		var bar := s >> 4
		var notes: Array = arp_bars[bar]
		arp[s] = int(notes[s & 3])

	# Big heroic power-chord swells on beat 1 & 3 of each bar
	var ch_a := PackedInt32Array()
	var ch_b := PackedInt32Array()
	var ch_c := PackedInt32Array()
	ch_a.resize(64)
	ch_b.resize(64)
	ch_c.resize(64)
	var hero_chords := [
		[54, 61, 66], # F#5
		[50, 57, 62], # D5
		[52, 59, 64], # E5
		[49, 56, 61], # C#5
	]
	for s in 64:
		var bar := s >> 4
		var b := s & 15
		if b == 0 or b == 6 or b == 8 or b == 12:
			var hc: Array = hero_chords[bar]
			ch_a[s] = int(hc[0])
			ch_b[s] = int(hc[1])
			ch_c[s] = int(hc[2])
		else:
			ch_a[s] = -2
			ch_b[s] = -2
			ch_c[s] = -2

	var kick := PackedInt32Array()
	var snare := PackedInt32Array()
	var hat := PackedInt32Array()
	var crash := PackedInt32Array()
	kick.resize(64)
	snare.resize(64)
	hat.resize(64)
	crash.resize(64)
	for s in 64:
		var b := s & 15
		# Double-time anime metal kick pattern
		kick[s] = 2 if (b == 0 or b == 2 or b == 6 or b == 8 or b == 10 or b == 14) else (1 if (s >= 48 and (b & 1) == 1) else 0)
		snare[s] = 2 if (b == 4 or b == 12) else (1 if (s >= 60 and b >= 12) else 0)
		hat[s] = 2 if (b == 2 or b == 6 or b == 10 or b == 14) else 1
		crash[s] = 1 if (b == 0) else 0

	return _render_sequence({
		"bpm": 168.0,
		"steps": 64,
		"loop": true,
		"lead": lead,
		"bass": bass,
		"arp": arp,
		"chord_a": ch_a,
		"chord_b": ch_b,
		"chord_c": ch_c,
		"kick": kick,
		"snare": snare,
		"hat": hat,
		"crash": crash,
		"lead_duty": 0.15,
		"lead_saw_mix": 0.65,
		"lead_detune": 1.0075,
		"lead_gain": 0.30,
		"lead_decay": 0.99975,
		"lead_sustain": 0.60,
		"bass_saw_mix": 0.68,
		"bass_gain": 0.34,
		"bass_decay": 0.99945,
		"arp_gain": 0.17,
		"arp_decay": 0.9989,
		"arp_duty": 0.18,
		"chord_gain": 0.19,
		"chord_decay": 0.9995,
		"kick_gain": 0.50,
		"snare_gain": 0.30,
		"hat_gain": 0.10,
		"crash_gain": 0.19,
		"drive": 1.35,
		"vibrato_depth": 0.005,
		"seed": 308877,
	})


# -----------------------------------------------------------------------------
# Track 4: VICTORY — Arcade KO Triumph Fanfare (140 BPM, C Major, One-Shot ~3.9s)
# -----------------------------------------------------------------------------
static func _synth_victory_track() -> AudioStreamWAV:
	# 36 steps at 140 BPM (~3.86s one-shot fanfare)
	# Ta-da-da-DAAA! -> bounce -> rising climb -> sustained glorious C6 triumph chord!
	var lead := PackedInt32Array([
		# Pickup & Opening Fanfare (0..7)
		72, 76, 79, 84, -2, -1, 79, 81,
		# Heroic Phrase (8..15)
		83, -2, 79, 81, 83, -2, 86, -1,
		# Final Triumphant Sustained C6 (16..35)
		84, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2,
	])

	var bass := PackedInt32Array([
		36, -1, 43, 48, -2, -1, 41, -1,
		43, -2, 43, 45, 47, -2, 43, -1,
		36, -2, -2, -2, -2, -2, -2, -2, 36, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2,
	])

	# Sparkling celebratory arpeggio flourish across the fanfare and finale
	var arp := PackedInt32Array([
		-1, -1, -1, 72, 76, 79, 77, 81,
		79, 83, 86, 83, 79, 83, 86, 91,
		72, 76, 79, 83, 84, 86, 88, 91, 96, -2, -1, -1, -1, -1, -1, -1, -1, -1, -1, -1,
	])

	# Brass/organ fanfare chords: C -> F -> G -> sustained Cmaj
	var ch_a := PackedInt32Array([
		60, -1, -1, 64, -2, -1, 65, -1,
		67, -2, -1, -1, 67, -2, 67, -1,
		64, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2,
	])
	var ch_b := PackedInt32Array([
		64, -1, -1, 67, -2, -1, 69, -1,
		71, -2, -1, -1, 71, -2, 71, -1,
		67, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2,
	])
	var ch_c := PackedInt32Array([
		67, -1, -1, 72, -2, -1, 72, -1,
		74, -2, -1, -1, 74, -2, 77, -1,
		72, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2, -2,
	])

	var kick := PackedInt32Array([
		2, 0, 0, 2, 0, 0, 1, 0,
		2, 0, 0, 1, 2, 0, 1, 0,
		2, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
	])
	var snare := PackedInt32Array([
		1, 1, 1, 2, 0, 0, 1, 1,
		2, 0, 1, 1, 2, 1, 1, 2,
		2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
	])
	var hat := PackedInt32Array([
		0, 0, 0, 0, 1, 1, 0, 0,
		0, 1, 1, 0, 0, 1, 0, 0,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
	])
	var crash := PackedInt32Array([
		0, 0, 0, 1, 0, 0, 0, 0,
		1, 0, 0, 0, 0, 0, 0, 0,
		1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
	])

	return _render_sequence({
		"bpm": 140.0,
		"steps": 36,
		"loop": false,
		"lead": lead,
		"bass": bass,
		"arp": arp,
		"chord_a": ch_a,
		"chord_b": ch_b,
		"chord_c": ch_c,
		"kick": kick,
		"snare": snare,
		"hat": hat,
		"crash": crash,
		"lead_duty": 0.30,
		"lead_saw_mix": 0.62,
		"lead_detune": 1.005,
		"lead_gain": 0.32,
		"lead_decay": 0.99993,
		"lead_sustain": 0.72,
		"bass_saw_mix": 0.45,
		"bass_gain": 0.36,
		"bass_decay": 0.99992,
		"arp_gain": 0.16,
		"arp_decay": 0.9990,
		"arp_duty": 0.25,
		"chord_gain": 0.24,
		"chord_decay": 0.99992,
		"kick_gain": 0.50,
		"snare_gain": 0.26,
		"hat_gain": 0.08,
		"crash_gain": 0.24,
		"drive": 1.22,
		"vibrato_depth": 0.0055,
		"end_fade_samples": int(SAMPLE_RATE * 0.75),
		"seed": 407777,
	})
