class_name Battle
extends Node2D

@export var char_stats: CharacterStats
@export var music_playlist: Array[AudioStream] = [
	preload("res://art/sfx/Dungeon Whispers.mp3"),
	preload("res://art/sfx/Goblins at Dawn.mp3"),
]

const VICTORY_DELAY := 1.2

@onready var battle_ui : BattleUI = $BattleUI
@onready var player_handler : PlayerHandler = $PlayerHandler
@onready var enemy_handler : EnemyHandler = $EnemyHandler
@onready var player : Player = $Player
@export var battle_stats: BattleStats


func _ready() -> void:
	if not char_stats:
		push_error("Battle lancé sans char_stats")
		return
	
	#Normalement on fait ça dans le "run" level de sorte à garder la vie, l'argent, et le deck entre les parties
	#var new_stats: CharacterStats = char_stats.create_instance()
	var new_stats = char_stats.duplicate()
	new_stats.health = char_stats.max_health
	new_stats.block = 0
	
	# Conserver les références aux decks existants
	new_stats.all_cards = char_stats.all_cards
	new_stats.deck = char_stats.deck
	new_stats.draw_pile = char_stats.draw_pile
	new_stats.discard = char_stats.discard

	player.stats = new_stats
	battle_ui.char_stats = new_stats
	
	if battle_stats:
		enemy_handler.setup_enemies(battle_stats)
	
	
	# Calculer le centre de la transition basé sur le background
	var background = $Background
	if background:
		var viewport_size = get_viewport().get_visible_rect().size
		var sprite_size = background.texture.get_size() * background.scale
		var center = (background.global_position + sprite_size / 2) / viewport_size
		await TransitionLayer.transition_out(1.5, center)

	enemy_handler.child_order_changed.connect(_on_enemies_child_order_changed)
	Events.enemy_turn_ended.connect(_on_enemy_turn_ended)
	
	Events.player_turn_ended.connect(player_handler.end_turn)
	Events.player_hand_discarded.connect(enemy_handler.start_turn)
	Events.player_died.connect(_on_player_died)
	
	start_battle(new_stats)
	battle_ui.initializ_card_pile_ui()
	
func start_battle(stats: CharacterStats) -> void:
	get_tree().paused = false
	MusicPlayer.play_playlist(music_playlist)
	enemy_handler.reset_enemy_actions()
	player_handler.start_battle(stats)
	#TODO Initialise card pile and button stuff

func _on_enemies_child_order_changed() -> void:
	if enemy_handler.get_child_count() == 0:
		if not is_instance_valid(self) or not is_inside_tree():
			return
			
		# Victoire : on laisse finir les animations puis on passe directement aux récompenses
		await get_tree().create_timer(VICTORY_DELAY).timeout
		if is_instance_valid(self) and is_inside_tree():
			Events.battle_won.emit()

func _on_enemy_turn_ended() -> void:
	player_handler.start_turn()
	enemy_handler.reset_enemy_actions()

func _on_player_died() -> void:
	if not is_instance_valid(self) or not is_inside_tree():
		return
	var tree = get_tree()
	if tree:
		await get_tree().create_timer(2.0).timeout
		if is_instance_valid(self):
			Events.battle_over_screen_requested.emit("Vaincu ..", BattleOverPanel.Type.LOSE)
