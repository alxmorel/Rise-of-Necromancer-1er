extends Node

func shake(thing: Node2D, strength: float, duration: float = 0.2) -> void:
	if not is_instance_valid(thing):
		return

	var original_pos := thing.position
	var shake_count := 10
	# Tween rattaché à l'objet secoué : il s'arrête tout seul si l'objet est libéré
	# (ex. ennemi tué pendant la secousse)
	var tween := thing.create_tween()

	for i in shake_count:
		var shake_offset := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
		var target := original_pos + strength * shake_offset
		if i % 2 == 0:
			target = original_pos
		tween.tween_property(thing, "position", target, duration / float(shake_count))
		strength *= 0.75
	tween.tween_property(thing, "position", original_pos, 0.0)
