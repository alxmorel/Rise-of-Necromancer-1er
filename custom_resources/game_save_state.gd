class_name GameSaveState
extends Resource

## Version du format : 2 = exemplaires uniques + progression du joueur
const CURRENT_VERSION := 2

@export var version := 1
@export var current_scene_path: String
@export var player_position: Vector2
@export var player_direction: Vector2
@export var character_stats: CharacterStats
@export var run_stats: RunStats
@export var player_progress: PlayerProgress
## Collection complète (chaque exemplaire une seule fois)
@export var all_cards: CardPile
## Ancien format (v1) : copies séparées des cartes du deck
@export var deck_cards: CardPile
## Format v2 : positions des cartes du deck dans all_cards
@export var deck_indices: Array[int] = []
@export var draw_pile_cards: CardPile
@export var discard_pile_cards: CardPile

func save_game_state(run_node: Node) -> void:
	if not run_node.stats or not run_node.character:
		return
	version = CURRENT_VERSION

	# Position : dans la salle actuelle, ou celle quittée pour un combat / des récompenses
	var player_rpg = run_node.get_tree().get_first_node_in_group("player_rpg")
	var room: Node = run_node.current_view.get_child(0) if run_node.current_view.get_child_count() > 0 else null
	if room and room.has_node("Player") and player_rpg:
		current_scene_path = room.scene_file_path
		player_position = player_rpg.global_position
		player_direction = player_rpg.last_direction
	elif not run_node.saved_map_state.is_empty():
		current_scene_path = run_node.saved_map_state.get("scene", "")
		player_position = run_node.saved_map_state.get("position", Vector2.ZERO)
		player_direction = run_node.saved_map_state.get("direction", Vector2.DOWN)
	elif room:
		current_scene_path = room.scene_file_path

	var character: CharacterStats = run_node.character
	character_stats = character.duplicate(true)
	# Les piles sont sauvegardées à part (voir ci-dessous)
	character_stats.all_cards = null
	character_stats.deck = null
	character_stats.draw_pile = null
	character_stats.discard = null

	all_cards = CardPile.new()
	deck_indices = []
	for card: Card in character.all_cards.cards:
		all_cards.cards.append(card.make_copy())
	for card: Card in character.deck.cards:
		var index := character.all_cards.cards.find(card)
		if index == -1:
			# Carte du deck absente de la collection : on la rajoute pour ne pas la perdre
			all_cards.cards.append(card.make_copy())
			index = all_cards.cards.size() - 1
		deck_indices.append(index)
	deck_cards = null
	draw_pile_cards = _copy_pile(character.draw_pile)
	discard_pile_cards = _copy_pile(character.discard)

	run_stats = run_node.stats
	if Progression.progress:
		player_progress = Progression.progress.duplicate(true)


func _copy_pile(pile: CardPile) -> CardPile:
	var copy := CardPile.new()
	if pile:
		for card: Card in pile.cards:
			copy.cards.append(card.make_copy())
	return copy


## Reconstitue le deck à partir de la collection (exemplaires partagés)
func build_deck(collection: CardPile) -> CardPile:
	var deck := CardPile.new()
	if version >= 2:
		for index in deck_indices:
			if index >= 0 and index < collection.cards.size():
				deck.cards.append(collection.cards[index])
		return deck
	# Ancien format : on retrouve chaque carte du deck dans la collection par id et niveau
	var available := collection.cards.duplicate()
	if deck_cards:
		for card: Card in deck_cards.cards:
			var match_index := available.find_custom(func(c: Card): return c.id == card.id and c.level == card.level)
			if match_index == -1:
				match_index = available.find_custom(func(c: Card): return c.id == card.id)
			if match_index == -1:
				var copy := card.make_copy()
				collection.cards.append(copy)
				deck.cards.append(copy)
			else:
				deck.cards.append(available[match_index])
				available.remove_at(match_index)
	return deck

func save_to_file(save_name: String = "save_1") -> void:
	var save_path = "user://saves/%s.tres" % save_name
	var dir = DirAccess.open("user://")
	if not dir.dir_exists("saves"):
		dir.make_dir("saves")
	ResourceSaver.save(self, save_path)

static func load_from_file(save_name: String = "save_1") -> GameSaveState:
	var save_path = "user://saves/%s.tres" % save_name
	if FileAccess.file_exists(save_path):
		return ResourceLoader.load(save_path, "", ResourceLoader.CACHE_MODE_IGNORE) as GameSaveState
	return null
