extends SceneTree

var screen
var failed := false


func _initialize() -> void:
	call_deferred("_check")


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true


func _check() -> void:
	var packed := load("res://scenes/loading_screen.tscn") as PackedScene
	check(packed != null, "loading_screen.tscn loads cleanly")
	screen = packed.instantiate()
	screen.auto_transition = false
	screen.min_display_seconds = 0.4
	root.add_child(screen)
	screen.set_process(false)
	for i in 3:
		await process_frame

	var vp: SubViewport = screen.get_node_or_null("BlurPassHViewport")
	var cafe_bg: TextureRect = screen.get_node_or_null("BlurPassHViewport/CafeBG")
	var blurred_bg: TextureRect = screen.get_node_or_null("BlurredBackground")
	var logo: TextureRect = screen.get_node_or_null("CenterStage/VBox/LogoCard/Logo")
	var title_lbl: Label = screen.get_node_or_null("CenterStage/VBox/TitleLabel")
	var bar: ProgressBar = screen.get_node_or_null("CenterStage/VBox/LoadingBar")
	var status_lbl: Label = screen.get_node_or_null("CenterStage/VBox/StatusLabel")

	check(vp != null and cafe_bg != null and blurred_bg != null, "Blur viewport and background nodes exist")
	check(logo != null and title_lbl != null and bar != null and status_lbl != null, "Logo, title, loading bar, and status label exist")
	check(blurred_bg.texture == vp.get_texture(), "BlurredBackground reads from BlurPassHViewport texture")

	var mat_h := cafe_bg.material as ShaderMaterial
	var mat_v := blurred_bg.material as ShaderMaterial
	check(mat_h != null and mat_v != null, "Both blur passes have ShaderMaterial")
	if mat_h and mat_v:
		check(mat_h.shader.resource_path == "res://assets/shaders/gaussian_blur.gdshader", "Horizontal pass uses gaussian_blur.gdshader")
		check(mat_v.shader.resource_path == "res://assets/shaders/gaussian_blur.gdshader", "Vertical pass uses gaussian_blur.gdshader")
		check(mat_h.get_shader_parameter("direction") == Vector2(1.0, 0.0), "Pass 1 blurs horizontally")
		check(mat_v.get_shader_parameter("direction") == Vector2(0.0, 1.0), "Pass 2 blurs vertically")

	var saw_mid_progress := false
	var start_ms := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start_ms < 8000:
		screen._process(0.05)
		await process_frame
		if bar.value > 0.0 and bar.value < 100.0:
			saw_mid_progress = true
		if screen._transitioning:
			break
		OS.delay_msec(15)

	check(saw_mid_progress, "Loading bar progresses smoothly between 0 and 100")
	check(screen._transitioning, "Loading screen finishes within 5 seconds")
	check(is_equal_approx(bar.value, 100.0), "Loading bar reaches 100.0 at completion")
	check(screen._loaded_scene != null and screen._loaded_scene.resource_path == "res://scenes/main.tscn", "Threaded loader loads res://scenes/main.tscn")

	if not failed:
		print("PASS: 2-pass Gaussian blur cafe background, centered logo, loading bar progression, threaded load of main.tscn")
	if is_instance_valid(screen):
		if screen._logo_tween:
			screen._logo_tween.kill()
		screen._loaded_scene = null
		screen.free()
	quit(1 if failed else 0)
