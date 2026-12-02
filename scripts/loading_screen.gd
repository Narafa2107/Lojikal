extends Control

const UIThemeScript = preload("res://scripts/ui_theme.gd")
const TARGET_SCENE_PATH := "res://scenes/main.tscn"

@export var min_display_seconds: float = 1.6
@export var auto_transition: bool = true

var _elapsed: float = 0.0
var _display_progress: float = 0.0
var _resource_loaded: bool = false
var _loaded_scene: PackedScene = null
var _transitioning: bool = false
var _logo_tween: Tween


func _ready() -> void:
	theme = UIThemeScript.create_theme()
	$BlurredBackground.texture = $BlurPassHViewport.get_texture()

	var logo_style := UIThemeScript._make_box(Color("#FFF8E7"), Color("#452414"), Color("#241209"), 6, 4, 18, 14, 14)
	$CenterStage/VBox/LogoCard.add_theme_stylebox_override("panel", logo_style)

	$CenterStage/VBox/LoadingBar.add_theme_stylebox_override("background", UIThemeScript.make_progress_bg())
	$CenterStage/VBox/LoadingBar.add_theme_stylebox_override("fill", UIThemeScript.make_progress_fill())
	$CenterStage/VBox/LoadingBar.value = 0.0
	$CenterStage/VBox/StatusLabel.text = "Menyiapkan kedai... 0%"
	$FadeOverlay.color = Color(0.11, 0.06, 0.04, 0.0)

	_logo_tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_logo_tween.tween_property($CenterStage/VBox/LogoCard, "scale", Vector2(1.035, 1.035), 0.8)
	_logo_tween.tween_property($CenterStage/VBox/LogoCard, "scale", Vector2.ONE, 0.8)

	ResourceLoader.load_threaded_request(TARGET_SCENE_PATH)


func _process(delta: float) -> void:
	if _transitioning:
		return

	_elapsed += delta
	var progress_arr: Array = []
	var status := ResourceLoader.load_threaded_get_status(TARGET_SCENE_PATH, progress_arr)
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		_resource_loaded = true
		if _loaded_scene == null:
			_loaded_scene = ResourceLoader.load_threaded_get(TARGET_SCENE_PATH) as PackedScene
	elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		if _loaded_scene == null:
			_loaded_scene = load(TARGET_SCENE_PATH) as PackedScene
		_resource_loaded = _loaded_scene != null

	var time_ratio := clampf(_elapsed / maxf(min_display_seconds, 0.05), 0.0, 1.0)
	var target := time_ratio if _resource_loaded else minf(time_ratio, 0.90)
	if not _resource_loaded and not progress_arr.is_empty():
		target = minf(target, maxf(0.15, float(progress_arr[0]) * 0.90))

	_display_progress = maxf(_display_progress, move_toward(_display_progress, target, delta * 1.4))
	$CenterStage/VBox/LoadingBar.value = _display_progress * 100.0
	$CenterStage/VBox/StatusLabel.text = "%s %d%%" % [_status_text_for(_display_progress), roundi(_display_progress * 100.0)]

	if _resource_loaded and _display_progress >= 1.0:
		_begin_transition()


func _status_text_for(progress: float) -> String:
	if progress < 0.30:
		return "Menyiapkan kedai..."
	if progress < 0.65:
		return "Memanaskan mesin kopi..."
	if progress < 0.95:
		return "Menata meja & menu..."
	return "Kedai siap dibuka!"


func _begin_transition() -> void:
	_transitioning = true
	if _logo_tween:
		_logo_tween.kill()
	if not auto_transition or _loaded_scene == null:
		return
	var fade := create_tween()
	fade.tween_property($FadeOverlay, "color:a", 1.0, 0.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fade.tween_callback(func():
		if is_inside_tree() and _loaded_scene != null:
			get_tree().change_scene_to_packed(_loaded_scene)
	)
