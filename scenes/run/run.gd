class_name Run
extends Node

const BATTLE_SCENE := preload("res://scenes/battle/battle.tscn")
const BATTLE_REWARDS_SCENE := preload("res://scenes/battle_reward/battle_reward.tscn")
const MAP_SCENE := preload("res://scenes/ui/map/school/school_room_cour_exterieur.tscn")
const SHOP_SCENE := preload("res://scenes/ui/map/school/shop.tscn")
const FALLBACK_GOLD_REWARD := 77
const PLAYER_LEVEL_UI := preload("res://scenes/ui/player_level_ui.gd")
const LEVEL_UP_POPUP := preload("res://scenes/ui/level_up_popup.gd")
const TALENT_VIEW := preload("res://scenes/ui/talent_view.gd")
const ATELIER_VIEW := preload("res://scenes/ui/atelier_view.gd")
const SHOP_VIEW := preload("res://scenes/ui/shop_view.gd")

## Musiques jouées pendant l'exploration (tirées au hasard, sans relance entre les salles)
const EXPLORATION_MUSIC: Array[AudioStream] = [
	preload("res://art/sfx/exterieur_music.mp3"),
	preload("res://art/Reloaded Installer .mp3"),
]

@export var run_startup: RunStartup
@onready var gold_ui = %GoldUI

@onready var current_view = $CurrentView
@onready var all_card_button : CardPileOpener = %AllCardButton
@onready var deck_view: CardPileView = %DeckView

@onready var map_button = %MapButton
@onready var battle_button = %BattleButton
@onready var shop_button = %ShopButton
@onready var rewards_button = %RewardsButton

var transition_layer: CanvasLayer
var transition_rect: ColorRect
var is_transitioning: bool = false

var stats: RunStats
var character: CharacterStats

var saved_map_state: Dictionary
var current_battle_stats: BattleStats

func _ready():
	if not run_startup:
		return

	stats = RunStats.new()

	match run_startup.type:
		RunStartup.Type.NEW_RUN:
			character = run_startup.picked_character.create_instance()
			Progression.bind(character, stats, PlayerProgress.new())
			_start_run()
			_change_view(MAP_SCENE)
		RunStartup.Type.CONTINUED_RUN:
			var save_state := GameSaveState.load_from_file("auto_save")
			if save_state:
				_apply_save_state(save_state)
				_start_run()

				if save_state.current_scene_path:
					var scene = load(save_state.current_scene_path) as PackedScene
					var new_room = _change_view(scene)
					if new_room.has_node("Player"):
						var player = new_room.get_node("Player")
						var saved_state = {
							"position": save_state.player_position,
							"direction": save_state.player_direction
						}
						player.restore_state(saved_state)


func _start_run() -> void:
	_setup_event_connections()
	setup_transition_layer()
	_setup_top_bar()
	_setup_progression_ui()


## Barre de niveau, popup de montée de niveau, talents et atelier (construits en code)
func _setup_progression_ui() -> void:
	var top_bar := $TopBar
	var bar_items := $TopBar/BarItems
	var level_ui: Control = PLAYER_LEVEL_UI.new()
	bar_items.add_child(level_ui)
	bar_items.move_child(level_ui, gold_ui.get_index() + 1)
	for view_script in [TALENT_VIEW, ATELIER_VIEW, SHOP_VIEW, LEVEL_UP_POPUP]:
		top_bar.add_child(view_script.new())


func _change_view(scene: PackedScene) -> Node:
	if current_view.get_child_count() > 0:
		current_view.get_child(0).queue_free()

	get_tree().paused = false
	var new_view := scene.instantiate()
	current_view.add_child(new_view)
	if new_view.has_node("Player"):
		MusicPlayer.play_playlist(EXPLORATION_MUSIC)
	#map.hide_map()
	 # Connecter les portails si présents
	for portal in new_view.get_tree().get_nodes_in_group("portals"):
		if not portal.room_transition_requested.is_connected(_on_room_transition_requested):
			portal.room_transition_requested.connect(_on_room_transition_requested)

	return new_view

func _setup_event_connections() -> void:
	Events.battle_won.connect(_on_battle_won)
	Events.battle_reward_exited.connect(_on_battle_reward_exited)
	Events.map_exited.connect(_on_map_exited)
	Events.shop_exited.connect(_change_view.bind(MAP_SCENE))
	Events.room_transition_requested.connect(_on_room_transition_requested)

	battle_button.pressed.connect(_change_view.bind(BATTLE_SCENE))
	map_button.pressed.connect(_change_view.bind(MAP_SCENE))
	rewards_button.pressed.connect(_change_view.bind(BATTLE_REWARDS_SCENE))
	shop_button.pressed.connect(_change_view.bind(SHOP_SCENE))

func _setup_top_bar():
	_bind_character_ui()
	all_card_button.pressed.connect(deck_view.show_current_view.bind("Deck", false, true, true))


func _on_battle_won() -> void:
	var reward_scene := _change_view(BATTLE_REWARDS_SCENE) as BattleReward
	reward_scene.run_stats = stats
	reward_scene.character_stats = character

	var gold := current_battle_stats.roll_gold_reward() if current_battle_stats else FALLBACK_GOLD_REWARD
	var xp := current_battle_stats.get_xp_reward() if current_battle_stats else BattleStats.DEFAULT_XP
	reward_scene.show_xp_gain(xp, Progression.progress.level if Progression.progress else 1)
	Progression.on_battle_won()
	Progression.add_xp(xp)
	reward_scene.add_gold_reward(gold)
	reward_scene.add_card_reward()


func _on_map_exited(room: Room, _saved_state: Dictionary = {}) -> void:
	match room.type:
		Room.Type.MONSTER:
			# L'état en mémoire fait foi (la zone hostile vient de sauvegarder) :
			# recharger le fichier risquerait de restaurer une sauvegarde périmée.
			saved_map_state = _saved_state
			current_battle_stats = room.battle_stats

			# Instancier la scène de bataille
			var battle_instance := BATTLE_SCENE.instantiate() as Battle
			battle_instance.char_stats = character
			battle_instance.battle_stats = room.battle_stats

			# Nettoyer la vue actuelle et ajouter la nouvelle
			if current_view.get_child_count() > 0:
				current_view.get_child(0).queue_free()

			# Ajouter la bataille et configurer les ennemis après
			current_view.add_child(battle_instance)

		Room.Type.SHOP:
			_change_view(SHOP_SCENE)
		Room.Type.BOSS:
			_change_view(BATTLE_SCENE)


func _on_room_transition_requested(target_scene: String, direction: Vector2, spawn_point: String) -> void:
	if is_transitioning:
		return

	is_transitioning = true

	# Créer un effet de transition (fade out)
	var tween = create_tween()
	tween.tween_property(transition_rect, "modulate:a", 1.0, 0.2)
	await tween.finished

	var scene = load(target_scene) as PackedScene
	var player: Node = null
	if scene:
		var new_room = _change_view(scene)
		if new_room.has_node("Player"):
			player = new_room.get_node("Player")
			player.initialize_in_new_scene(spawn_point, direction)
	else:
		push_error("Scène de destination introuvable : %s" % target_scene)

	# Toujours rendre la main, même si la scène ou le joueur est introuvable
	tween = create_tween()
	tween.tween_property(transition_rect, "modulate:a", 0.0, 0.2)
	is_transitioning = false
	if player:
		await player.transition_finished


func setup_transition_layer():
	transition_layer = CanvasLayer.new()
	transition_layer.layer = 100  # S'assurer qu'il est au-dessus de tout

	transition_rect = ColorRect.new()
	transition_rect.color = Color.BLACK
	transition_rect.modulate.a = 0  # Commencer transparent
	transition_rect.set_anchors_preset(Control.PRESET_FULL_RECT)  # Couvrir tout l'écran
	transition_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	transition_layer.add_child(transition_rect)
	add_child(transition_layer)


func _on_battle_reward_exited() -> void:
	# Sauvegarde automatique : récompenses et XP ne sont jamais perdues
	save_game("auto_save")
	_bind_character_ui()

	if saved_map_state.is_empty():
		_change_view(MAP_SCENE)
		return

	var scene = load(saved_map_state.scene) as PackedScene
	var new_room = _change_view(scene)

	if new_room.has_node("Player"):
		var player = new_room.get_node("Player")
		player.restore_state(saved_map_state)


func save_game(save_name: String = "save_1") -> void:
	var save_state = GameSaveState.new()
	save_state.save_game_state(self)
	save_state.save_to_file(save_name)

func load_game(save_name: String = "save_1") -> void:
	var save_state = GameSaveState.load_from_file(save_name)
	if not save_state:
		return

	if save_state.character_stats:
		_apply_save_state(save_state)
	# Charger la scène et la position du joueur
	if save_state.current_scene_path:
		var scene = load(save_state.current_scene_path) as PackedScene
		var new_room = _change_view(scene)
		if new_room.has_node("Player"):
			var player = new_room.get_node("Player")
			var saved_state = {
				"position": save_state.player_position,
				"direction": save_state.player_direction
			}
			player.restore_state(saved_state)


func _apply_save_state(save_state: GameSaveState) -> void:
	character = save_state.character_stats
	character.all_cards = save_state.all_cards if save_state.all_cards else CardPile.new()
	character.deck = save_state.build_deck(character.all_cards)
	character.draw_pile = save_state.draw_pile_cards if save_state.draw_pile_cards else CardPile.new()
	character.discard = save_state.discard_pile_cards if save_state.discard_pile_cards else CardPile.new()
	stats = save_state.run_stats if save_state.run_stats else RunStats.new()
	Progression.bind(character, stats, save_state.player_progress)
	_bind_character_ui()


## Relie l'interface (or, deck) au personnage courant (remplacé à chaque chargement)
func _bind_character_ui() -> void:
	gold_ui.run_stats = stats
	all_card_button.deck_pile = character.deck
	all_card_button.card_pile = character.all_cards
	deck_view.deck_pile = character.deck
	deck_view.card_pile = character.all_cards
