extends Area2D

signal room_transition_requested(target_scene: String, spawn_point: String)

@export_file("*.tscn") var target_scene: String  # Pour sélectionner la scène cible dans l'éditeur
@export var target_spawn_point: String = "SpawnPoint"  # Nom du point de spawn dans la scène cible

enum TransitionDirection { UP, DOWN, LEFT, RIGHT }
@export var transition_direction: TransitionDirection

func _ready():
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D):
	print("AHAHAHAHAH")
	if body.is_in_group("player_rpg"):
		if target_scene:
			var direction = get_direction_vector()
			room_transition_requested.emit(target_scene, direction, target_spawn_point)


# Convertir l'enum en Vector2
func get_direction_vector() -> Vector2:
	match transition_direction:
		TransitionDirection.UP:
			return Vector2.UP
		TransitionDirection.DOWN:
			return Vector2.DOWN
		TransitionDirection.LEFT:
			return Vector2.LEFT
		TransitionDirection.RIGHT:
			return Vector2.RIGHT
		_:
			return Vector2.UP  # Direction par défaut
