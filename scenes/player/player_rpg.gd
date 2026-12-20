extends CharacterBody2D

signal transition_finished


@export var walk_speed = 300.0
const TILE_SIZE = 16

@onready var animated_sprite = $LightOccluder2D/AnimatedSprite2D
@onready var camera = $Camera2D

var initial_position = Vector2(0,0)
var input_direction = Vector2(0,0)
var is_moving: bool = false
var percent_move_to_next_tile: float = 0.0
var last_direction = Vector2.DOWN

enum PlayerState { IDLE, TURNING, WALKING}
enum FaceDirection {LEFT, RIGHT, UP, DOWN}

var player_state = PlayerState.IDLE
var facing_direction = FaceDirection.DOWN

var controls_enabled: bool = true
var is_transitioning: bool = false
var can_move: bool = true

func _ready():
	animated_sprite.animation_finished.connect(_on_animation_finished)
	# Chercher tous les NPCs dans la scène et connecter leurs signaux
	get_tree().call_group("npcs", "connect", "dialogue_state_changed", _on_dialogue_state_changed)

func _on_dialogue_state_changed(is_in_dialogue: bool) -> void:
	can_move = !is_in_dialogue
	if is_in_dialogue:
		# Arrêter tout mouvement en cours
		input_direction = Vector2.ZERO
		velocity = Vector2.ZERO
		is_moving = false
		# Forcer l'animation idle dans la dernière direction
		play_idle_animation(last_direction)

func _physics_process(delta):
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
	var new_input_direction = Vector2.ZERO
	var just_pressed_direction = Vector2.ZERO
	
	# Vérifier les appuis uniques (just_pressed)
	if input_direction.y == 0:
		just_pressed_direction.x = int(Input.is_action_just_pressed("move_right")) - int(Input.is_action_just_pressed("move_left"))
	if input_direction.x == 0:
		just_pressed_direction.y = int(Input.is_action_just_pressed("move_down")) - int(Input.is_action_just_pressed("move_up"))
	
	# Vérifier les touches maintenues
	if input_direction.y == 0:
		new_input_direction.x = int(Input.is_action_pressed("move_right")) - int(Input.is_action_pressed("move_left"))
	if input_direction.x == 0:
		new_input_direction.y = int(Input.is_action_pressed("move_down")) - int(Input.is_action_pressed("move_up"))

	if new_input_direction != Vector2.ZERO:
		if just_pressed_direction != Vector2.ZERO and just_pressed_direction != last_direction:
			play_turn_animation(new_input_direction)
		else:
			input_direction = new_input_direction
			last_direction = new_input_direction
			play_walk_animation(input_direction)
	else:
		input_direction = Vector2.ZERO
		play_idle_animation(last_direction)

	# Mettre à jour la vitesse en fonction de la direction d'entrée
	velocity = input_direction * walk_speed
	
	
func move(delta):
	percent_move_to_next_tile += walk_speed * delta
	if percent_move_to_next_tile >= 1.0:
		position = initial_position + (TILE_SIZE * input_direction)
		percent_move_to_next_tile = 0.0
		is_moving = false
	else:
		position = initial_position + (TILE_SIZE * input_direction * percent_move_to_next_tile)
	move_and_slide()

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
		

func play_turn_animation(new_direction: Vector2):
	player_state = PlayerState.TURNING
	if new_direction.x > 0:
		animated_sprite.play("TurnRight")
	elif new_direction.x < 0:
		animated_sprite.play("TurnLeft")
	elif new_direction.y < 0:
		animated_sprite.play("TurnUp")
	elif new_direction.y > 0:
		animated_sprite.play("TurnDown")


func _on_animation_finished():
	if player_state == PlayerState.TURNING:
		player_state = PlayerState.IDLE
		last_direction = input_direction
		is_moving = true
		initial_position = position
		play_walk_animation(last_direction)
		
		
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
	is_moving = false
	percent_move_to_next_tile = 0.0
	player_state = PlayerState.IDLE
	
	play_idle_animation(last_direction)

	enable_controls()
