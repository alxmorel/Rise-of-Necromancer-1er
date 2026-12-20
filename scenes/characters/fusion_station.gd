class_name FusionStation
extends Area2D
## Chaudron de la salle d'alchimie : ouvre l'atelier de fusion quand le joueur est à côté.

@export var radius := 95.0
@export var prompt_text := "Espace : Atelier de fusion"

var _player_near := false
var _prompt: Label


func _ready() -> void:
	collision_layer = 0
	collision_mask = 8
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	add_child(shape)

	_prompt = Label.new()
	_prompt.text = prompt_text
	_prompt.add_theme_font_size_override("font_size", 14)
	_prompt.add_theme_color_override("font_color", Color(0.85, 0.7, 1.0))
	_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	_prompt.add_theme_constant_override("outline_size", 5)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.size = Vector2(240, 24)
	_prompt.position = Vector2(-120, -radius - 30)
	_prompt.z_index = 10
	_prompt.hide()
	add_child(_prompt)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _unhandled_input(event: InputEvent) -> void:
	if _player_near and event.is_action_pressed("interact") and not get_tree().paused:
		get_viewport().set_input_as_handled()
		Events.atelier_requested.emit()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player_rpg"):
		_player_near = true
		_prompt.show()


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player_rpg"):
		_player_near = false
		_prompt.hide()
