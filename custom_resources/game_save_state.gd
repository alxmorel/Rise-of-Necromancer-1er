class_name GameSaveState
extends Resource

@export var current_scene_path: String
@export var player_position: Vector2
@export var player_direction: Vector2
@export var character_stats: CharacterStats
@export var run_stats: RunStats
@export var all_cards: CardPile
@export var deck_cards: CardPile
@export var draw_pile_cards: CardPile
@export var discard_pile_cards: CardPile

func save_game_state(run_node: Node) -> void:
	if not run_node.stats or not run_node.character:
		return

	var player_rpg = run_node.get_tree().get_first_node_in_group("player_rpg")
	if player_rpg:
		player_position = player_rpg.global_position
		player_direction = player_rpg.last_direction
	
	if run_node.current_view.get_child_count() > 0:
		current_scene_path = run_node.current_view.get_child(0).scene_file_path
	
	# Sauvegarder les stats du personnage
	if run_node.character:
		character_stats = run_node.character.duplicate(true)
		# Créer de nouvelles piles pour la sauvegarde
		
		all_cards = CardPile.new()
		deck_cards = CardPile.new()
		draw_pile_cards = CardPile.new()
		discard_pile_cards = CardPile.new()
		
		# Copier les cartes
		for card in run_node.all_card_button.card_pile.cards:
			var new_card := card.duplicate() as Card
			new_card.level = card.level
			new_card.current_xp = card.current_xp
			new_card.xp_to_next_level = card.xp_to_next_level
			new_card.times_played = card.times_played
			all_cards.cards.append(new_card)
		
		for card in run_node.all_card_button.deck_pile.cards:
			var new_card := card.duplicate() as Card
			new_card.level = card.level
			new_card.current_xp = card.current_xp
			new_card.xp_to_next_level = card.xp_to_next_level
			new_card.times_played = card.times_played
			deck_cards.cards.append(new_card)
			
		for card in run_node.character.draw_pile.cards:
			var new_card := card.duplicate() as Card
			new_card.level = card.level
			new_card.current_xp = card.current_xp
			new_card.xp_to_next_level = card.xp_to_next_level
			new_card.times_played = card.times_played
			draw_pile_cards.cards.append(new_card)
			
		for card in run_node.character.discard.cards:
			var new_card := card.duplicate() as Card
			new_card.level = card.level
			new_card.current_xp = card.current_xp
			new_card.xp_to_next_level = card.xp_to_next_level
			new_card.times_played = card.times_played
			discard_pile_cards.cards.append(new_card)
		
	# Sauvegarder les stats de la run
	if run_node.stats:
		run_stats = run_node.stats

func save_to_file(save_name: String = "save_1") -> void:
	var save_path = "user://saves/%s.tres" % save_name
	var dir = DirAccess.open("user://")
	if not dir.dir_exists("saves"):
		dir.make_dir("saves")
	ResourceSaver.save(self, save_path)

static func load_from_file(save_name: String = "save_1") -> GameSaveState:
	var save_path = "user://saves/%s.tres" % save_name
	if FileAccess.file_exists(save_path):
		return load(save_path) as GameSaveState
	return null
