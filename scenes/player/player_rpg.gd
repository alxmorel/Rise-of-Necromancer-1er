extends CharacterBody2D

signal transition_finished


@export var walk_speed = 300.0

@onready var animated_sprite = $LightOccluder2D/AnimatedSprite2D
@onready var camera = $Camera2D

var input_direction = Vector2(0,0)
var last_direction = Vector2.DOWN

var controls_enabled: bool = true
var is_transitioning: bool = false
var can_move: bool = true

func _ready():
	# Chercher tous les NPCs dans la scène et connecter leurs signaux
	get_tree().call_group("npcs", "connect", "dialogue_state_changed", _on_dialogue_state_changed)
	_fit_camera_to_room()


## Empêche la caméra de montrer du vide hors de la carte de la salle
## (uniquement sur les axes où la carte est plus grande que l'écran)
func _fit_camera_to_room() -> void:
	var map := get_parent().get_node_or_null("NecroGenMap") as Sprite2D
	if not map or not map.texture:
		return
	var rect: Rect2 = map.get_global_transform() * map.get_rect()
	var view_size: Vector2 = get_viewport_rect().size / camera.zoom
	# Carte plus grande que l'écran : la caméra reste dedans.
	# Carte plus petite : la caméra est figée, centrée sur la carte.
	if rect.size.x >= view_size.x:
		camera.limit_left = int(ceil(rect.position.x))
		camera.limit_right = int(floor(rect.end.x))
	else:
		camera.limit_left = int(rect.get_center().x - view_size.x / 2.0)
		camera.limit_right = camera.limit_left + int(ceil(view_size.x))
	if rect.size.y >= view_size.y:
		camera.limit_top = int(ceil(rect.position.y))
		camera.limit_bottom = int(floor(rect.end.y))
	else:
		camera.limit_top = int(rect.get_center().y - view_size.y / 2.0)
		camera.limit_bottom = camera.limit_top + int(ceil(view_size.y))

func _on_dialogue_state_changed(is_in_dialogue: bool) -> void:
	can_move = !is_in_dialogue
	if is_in_dialogue:
		# Arrêter tout mouvement en cours
		input_direction = Vector2.ZERO
		velocity = Vector2.ZERO
		# Forcer l'animation idle dans la dernière direction
		play_idle_animation(last_direction)

func _physics_process(_delta):
	if not can_move or is_transitioning:
		return
		
	if not is_transitioning:
		process_player_input()
	move_and_slide()
	
func _on_transition_started():
	is_transitioning = true
	velocity = Vector2.ZERO
	input_direction = Vector2.ZERO
	play_idle_animation(last_direction)
	camera.position_smoothing_enabled = false

func initialize_in_new_scene(spawn_point_name: String, direction: Vector2):
	is_transitioning = true
	
	await get_tree().process_frame
	
	camera.position_smoothing_enabled = false
	
	# Chercher le bon point de spawn par son nom
	var spawn_points = get_tree().get_nodes_in_group("spawn_points")
	var target_spawn = null
	
	for spawn in spawn_points:
		if spawn.name == spawn_point_name:
			target_spawn = spawn
			break
	
	# Si on ne trouve pas le spawn point spécifique, utiliser le premier disponible
	if not target_spawn and spawn_points.size() > 0:
		target_spawn = spawn_points[0]
	   
	if target_spawn:
		global_position = target_spawn.global_position
		last_direction = direction
		
		play_walk_animation(last_direction)
		
		# Créer le tween pour le mouvement d'entrée
		var tween = create_tween()
		var target_pos = global_position + (direction * 32)
		
		tween.tween_property(self, "global_position", target_pos, 0.5)
		await tween.finished
		play_idle_animation(last_direction)
		
		is_transitioning = false
		transition_finished.emit()

func process_player_input():
	# get_vector combine les axes : Z+D, S+Q... donnent un déplacement en diagonale
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if direction != Vector2.ZERO:
		input_direction = direction
		last_direction = direction
		play_walk_animation(direction)
	else:
		input_direction = Vector2.ZERO
		play_idle_animation(last_direction)

	velocity = input_direction * walk_speed


func play_walk_animation(direction):
	if direction.x > 0:
		animated_sprite.play("WalkRight")
	elif direction.x < 0:
		animated_sprite.play("WalkLeft")
	elif direction.y < 0:
		animated_sprite.play("WalkUp")
	elif direction.y > 0:
		animated_sprite.play("WalkBottom")

func play_idle_animation(direction):
	if direction.x > 0:
		animated_sprite.play("IdleRight")
	elif direction.x < 0:
		animated_sprite.play("IdleLeft")
	elif direction.y < 0:
		animated_sprite.play("IdleUp")
	elif direction.y > 0:
		animated_sprite.play("IdleDown")
		

# activer/désactiver les contrôles
func disable_controls():
	controls_enabled = false
	# Arrêter le mouvement en cours
	velocity = Vector2.ZERO
	input_direction = Vector2.ZERO
	play_idle_animation(last_direction)

func enable_controls():
	controls_enabled = true

func restore_state(state: Dictionary) -> void:			
	await get_tree().process_frame
	
	transform.origin = state.position
	last_direction = state.direction

	input_direction = state.direction
	velocity = Vector2.ZERO
	
	play_idle_animation(last_direction)

	enable_controls()
