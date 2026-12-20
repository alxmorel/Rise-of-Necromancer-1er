extends Node

@export var music_transi: AudioStream = preload("res://art/sfx/swoosh_gobelin transition.wav")

var current_layer: CanvasLayer

func transition_in(duration: float = 1.5) -> void:
	# Créer une nouvelle instance de transition
	current_layer = CanvasLayer.new()
	current_layer.layer = 100
	
	var transition_rect = ColorRect.new()
	transition_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	transition_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	current_layer.add_child(transition_rect)
	
	var shader_material = ShaderMaterial.new()
	shader_material.shader = load("res://shaders/circle_transition.gdshader")
	transition_rect.material = shader_material
	
	shader_material.set_shader_parameter("center", Vector2(0.5, 0.5))
	shader_material.set_shader_parameter("smoothness", 0.2)
	
	get_tree().root.add_child(current_layer)

	# Couper la musique d'exploration et jouer le son de transition
	MusicPlayer.stop()
	SFXPlayer.play(music_transi)
	
	
	var tween = create_tween()
	tween.tween_method(
		func(value: float): 
			shader_material.set_shader_parameter("progress", 1.0 - value),
		0.0, 1.0, duration
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	await tween.finished
		# Attendre 2 secondes pendant que l'écran est noir

func transition_out(duration: float = 1.5, center: Vector2 = Vector2(0.5, 0.5)) -> void:
	if not current_layer:
		return
		
	var shader_material = current_layer.get_child(0).material
	shader_material.set_shader_parameter("center", center)
	shader_material.set_shader_parameter("progress", 0.0)
	
	var tween = create_tween()
	tween.tween_method(
		func(value: float): 
			shader_material.set_shader_parameter("progress", 1.0 - value),
		1.0, 0.0, duration
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tween.finished
	
	current_layer.queue_free()
	current_layer = null
