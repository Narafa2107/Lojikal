extends Control

var pulse: Tween


func show_balance(total: int, animate: bool = true) -> void:
	$JumlahCoin.text = str(total)
	if pulse:
		pulse.kill()
	$Icon.scale = Vector2.ONE 
	if animate:
		pulse = create_tween().set_trans(Tween.TRANS_QUAD)
		pulse.tween_property($Icon, "scale", Vector2.ONE * 1.35, 0.08).set_ease(Tween.EASE_OUT)
		pulse.tween_property($Icon, "scale", Vector2.ONE, 0.14).set_ease(Tween.EASE_IN_OUT)
