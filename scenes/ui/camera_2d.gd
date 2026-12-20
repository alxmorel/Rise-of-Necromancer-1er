extends Camera2D

@export var target: Node2D

func _physics_process(delta):
	#global_position=global_position.lerp(target.global_position, 0.1)
	global_position = global_position.lerp(target.global_position, (15 * delta))
	if global_position.distance_to(target.global_position) <= 5 :
		position = position.round()
		
