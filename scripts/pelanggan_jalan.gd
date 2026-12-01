extends AnimatedSprite2D

@export var speed: float = 70.0
@export var left_limit: float = 24.0
@export var right_limit: float = 336.0


func _process(delta: float) -> void:
	var target_x := left_limit if flip_h else right_limit
	position.x = move_toward(position.x, target_x, speed * delta)
	if is_equal_approx(position.x, target_x):
		flip_h = not flip_h
