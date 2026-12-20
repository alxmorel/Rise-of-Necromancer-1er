extends Area2D

signal battle_triggered

#const BATTLES_PATH = "res://battles/"

@export var battle_chance: float = 0.2  # Chance de déclencher un combat par tick
@export var check_interval: float = 1.0  # Intervalle en secondes entre chaque vérification
@export_file("*.tscn") var battle_scene: String
@export var battle_stats: Array[BattleStats]


var player_inside: bool = false
var timer: Timer

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	timer = Timer.new()
	add_child(timer)
	timer.wait_time = check_interval
	timer.timeout.connect(_on_timer_timeout)
	
	#load_battle_scenes()
	

#func load_battle_scenes() -> void:
	#var dir = DirAccess.open(BATTLES_PATH)
	#if dir:
		#dir.list_dir_begin()
		#var file_name = dir.get_next()
		#
		#while file_name != "":
			#if file_name.ends_with(".tres"):
				#var battle_stat = load(BATTLES_PATH + file_name)
				#if battle_stat is BattleStats:
					#battle_stats.append(battle_stat)
			#file_name = dir.get_next()

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player_rpg"):
		player_inside = true
		timer.start()

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player_rpg"):
		player_inside = false
		timer.stop()

func _on_timer_timeout() -> void:
	if not player_inside:
		return
		
	# Vérifier si le joueur se déplace
	var player = get_tree().get_first_node_in_group("player_rpg")
	if player and player.velocity.length() > 0:
		if randf() < battle_chance:
			trigger_battle()

func trigger_battle() -> void:
	timer.stop()
	var selected_battle = select_battle_scene()
	if selected_battle:
		var player_rpg = get_tree().get_first_node_in_group("player_rpg")
		var run = get_tree().get_first_node_in_group("run")
		
		if player_rpg and run:
			
			await TransitionLayer.transition_in()
			
			# Sauvegarder l'état complet du jeu
			run.save_game("auto_save")
			
			# Préparer l'état pour la transition avec le character
			var current_scene_path = ""
			if run.current_view.get_child_count() > 0:
				current_scene_path = run.current_view.get_child(0).scene_file_path
			
			var saved_state = {
				"scene": current_scene_path,
				"position": player_rpg.global_position,
				"direction": player_rpg.last_direction,
			}
			
			# Créer et configurer la room
			var room = Room.new()
			room.type = Room.Type.MONSTER
			room.battle_stats = selected_battle
			
			# Émettre l'événement avec l'état sauvegardé
			Events.map_exited.emit(room, saved_state)

func _on_battle_over(_text: String, _type: int) -> void:
	pass
	# Déconnecter le signal pour éviter les doublons
	#Events.battle_over_screen_requested.disconnect(_on_battle_over)

func select_battle_scene() -> BattleStats:
	var total_weight := 0.0
	var accumulated_weight := 0.0
	
	# Calculer le poids total
	for battle in battle_stats:
		total_weight += battle.weight
	
	# Calculer les poids cumulés
	for battle in battle_stats:
		accumulated_weight += battle.weight
		battle.accumulated_weight = accumulated_weight / total_weight  # Normaliser entre 0 et 1
	
	# Générer un nombre aléatoire entre 0 et 1
	var random_value := randf()
	
	# Sélectionner la bataille en fonction du poids
	for battle in battle_stats:
		if random_value <= battle.accumulated_weight:
			return battle
	
	# Fallback sur la première bataille si rien n'est sélectionné
	return battle_stats[0] if not battle_stats.is_empty() else null
