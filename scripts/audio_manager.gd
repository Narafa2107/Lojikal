extends Node

const BGM_CAFE = preload("res://assets/audio/bgm_cafe_cozy_loop.wav")
const AMB_DAPUR_KOPI = preload("res://assets/audio/amb_dapur_kopi.wav")
const AMB_AREA_DUDUK = preload("res://assets/audio/amb_area_duduk.wav")
const SFX_KASIR = preload("res://assets/audio/sfx_kasir.wav")
const SFX_UI_CLICK = preload("res://assets/audio/sfx_ui_click.wav")
const SFX_TAP_DAPUR = preload("res://assets/audio/sfx_tap_dapur.wav")
const SFX_UPGRADE = preload("res://assets/audio/sfx_upgrade.wav")
const SFX_KOIN_TIP = preload("res://assets/audio/sfx_koin_tip.wav")

const BGM_VOLUME_DB := -9.0
const AMB_VOLUME_DB := -12.0
const DINING_AMB_VOLUME_DB := -14.0
const AMB_SILENT_DB := -40.0
const MUTE_DB := -80.0
const SFX_POOL_SIZE := 6
const SETTINGS_PATH := "user://audio_settings.cfg"

var bgm_player: AudioStreamPlayer
var amb_player: AudioStreamPlayer
var dining_amb_player: AudioStreamPlayer
var music_volume: float = 1.0
var sfx_volume: float = 1.0
var ambience_volume: float = 1.0
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_index: int = 0
var _amb_active: bool = false
var _amb_tween: Tween
var _dining_amb_active: bool = false
var _dining_amb_tween: Tween
var play_counts: Dictionary = {"cashier": 0, "coin_tip": 0, "ui_click": 0, "tap": 0, "upgrade": 0}


func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		load_settings()

	bgm_player = AudioStreamPlayer.new()
	bgm_player.name = "BGMPlayer"
	bgm_player.stream = BGM_CAFE
	bgm_player.volume_db = _effective_db(BGM_VOLUME_DB, music_volume)
	add_child(bgm_player)
	bgm_player.finished.connect(_on_bgm_finished)
	bgm_player.play()

	amb_player = AudioStreamPlayer.new()
	amb_player.name = "KitchenAmbiencePlayer"
	amb_player.stream = AMB_DAPUR_KOPI
	amb_player.volume_db = AMB_SILENT_DB
	add_child(amb_player)
	amb_player.finished.connect(_on_amb_finished)

	dining_amb_player = AudioStreamPlayer.new()
	dining_amb_player.name = "DiningAmbiencePlayer"
	dining_amb_player.stream = AMB_AREA_DUDUK
	dining_amb_player.volume_db = AMB_SILENT_DB
	add_child(dining_amb_player)
	dining_amb_player.finished.connect(_on_dining_amb_finished)

	for i in range(SFX_POOL_SIZE):
		var sfx := AudioStreamPlayer.new()
		sfx.name = "SFXPlayer_%d" % i
		add_child(sfx)
		_sfx_pool.append(sfx)


func _on_bgm_finished() -> void:
	if is_inside_tree() and bgm_player and not bgm_player.playing:
		bgm_player.play()


func _on_amb_finished() -> void:
	if is_inside_tree() and _amb_active and amb_player and not amb_player.playing:
		amb_player.play()


func _on_dining_amb_finished() -> void:
	if is_inside_tree() and _dining_amb_active and dining_amb_player and not dining_amb_player.playing:
		dining_amb_player.play()


func _effective_db(base_db: float, level: float) -> float:
	if level <= 0.001:
		return MUTE_DB
	return base_db + linear_to_db(clampf(level, 0.001, 1.0))


func _play_sfx(stream: AudioStream, volume_db: float, pitch_scale: float) -> void:
	if _sfx_pool.is_empty() or stream == null or sfx_volume <= 0.001:
		return
	var player: AudioStreamPlayer = _sfx_pool[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_pool.size()
	player.stream = stream
	player.set_meta("base_db", volume_db)
	player.volume_db = _effective_db(volume_db, sfx_volume)
	player.pitch_scale = pitch_scale
	player.play()


func play_cashier() -> void:
	play_counts["cashier"] = int(play_counts["cashier"]) + 1
	_play_sfx(SFX_KASIR, -4.0, randf_range(0.98, 1.03))


func play_coin_tip() -> void:
	play_counts["coin_tip"] = int(play_counts["coin_tip"]) + 1
	_play_sfx(SFX_KOIN_TIP, -4.0, randf_range(0.97, 1.04))


func play_ui_click() -> void:
	play_counts["ui_click"] = int(play_counts["ui_click"]) + 1
	_play_sfx(SFX_UI_CLICK, -6.0, randf_range(0.97, 1.03))


func play_tap() -> void:
	play_counts["tap"] = int(play_counts["tap"]) + 1
	_play_sfx(SFX_TAP_DAPUR, -5.0, randf_range(0.95, 1.06))


func play_upgrade() -> void:
	play_counts["upgrade"] = int(play_counts["upgrade"]) + 1
	_play_sfx(SFX_UPGRADE, -4.0, 1.0)


func set_kitchen_brew_ambience(active: bool) -> void:
	if active == _amb_active:
		return
	_amb_active = active
	if _amb_tween:
		_amb_tween.kill()
		_amb_tween = null
	if active:
		if not amb_player.playing:
			amb_player.volume_db = AMB_SILENT_DB
			amb_player.play()
		_amb_tween = create_tween()
		_amb_tween.tween_property(amb_player, "volume_db", _effective_db(AMB_VOLUME_DB, ambience_volume), 0.18)
	else:
		if amb_player.playing:
			_amb_tween = create_tween()
			_amb_tween.tween_property(amb_player, "volume_db", AMB_SILENT_DB, 0.22)
			_amb_tween.tween_callback(func():
				if not _amb_active and amb_player:
					amb_player.stop()
			)


func is_kitchen_ambience_active() -> bool:
	return _amb_active


func set_dining_ambience(active: bool) -> void:
	if active == _dining_amb_active:
		return
	_dining_amb_active = active
	if _dining_amb_tween:
		_dining_amb_tween.kill()
		_dining_amb_tween = null
	if active:
		if not dining_amb_player.playing:
			dining_amb_player.volume_db = AMB_SILENT_DB
			dining_amb_player.play()
		_dining_amb_tween = create_tween()
		_dining_amb_tween.tween_property(dining_amb_player, "volume_db", _effective_db(DINING_AMB_VOLUME_DB, ambience_volume), 0.25)
	else:
		if dining_amb_player.playing:
			_dining_amb_tween = create_tween()
			_dining_amb_tween.tween_property(dining_amb_player, "volume_db", AMB_SILENT_DB, 0.25)
			_dining_amb_tween.tween_callback(func():
				if not _dining_amb_active and dining_amb_player:
					dining_amb_player.stop()
			)


func is_dining_ambience_active() -> bool:
	return _dining_amb_active


func set_music_volume(level: float) -> void:
	music_volume = clampf(level, 0.0, 1.0)
	if bgm_player:
		bgm_player.volume_db = _effective_db(BGM_VOLUME_DB, music_volume)


func set_sfx_volume(level: float) -> void:
	sfx_volume = clampf(level, 0.0, 1.0)
	for player in _sfx_pool:
		if player.playing and player.has_meta("base_db"):
			player.volume_db = _effective_db(float(player.get_meta("base_db")), sfx_volume)


func set_ambience_volume(level: float) -> void:
	ambience_volume = clampf(level, 0.0, 1.0)
	if _amb_active and amb_player:
		if _amb_tween:
			_amb_tween.kill()
			_amb_tween = null
		amb_player.volume_db = _effective_db(AMB_VOLUME_DB, ambience_volume)
	if _dining_amb_active and dining_amb_player:
		if _dining_amb_tween:
			_dining_amb_tween.kill()
			_dining_amb_tween = null
		dining_amb_player.volume_db = _effective_db(DINING_AMB_VOLUME_DB, ambience_volume)


func save_settings() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio", "ambience", ambience_volume)
	cfg.save(SETTINGS_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	music_volume = clampf(float(cfg.get_value("audio", "music", 1.0)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx", 1.0)), 0.0, 1.0)
	ambience_volume = clampf(float(cfg.get_value("audio", "ambience", 1.0)), 0.0, 1.0)
