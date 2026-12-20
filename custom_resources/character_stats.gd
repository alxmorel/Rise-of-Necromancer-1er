class_name CharacterStats
extends Stats

@export_group("Visuals")
@export var character_name: String
@export_multiline var description: String
@export var portrait: Texture

@export_group("Gameplay Data")
@export var starting_deck: CardPile
@export var draftable_cards: CardPile
@export var card_per_turn: int
## PA disponibles au premier tour d'un combat
@export var starting_mana := 3
## PA gagnés en plus à chaque nouveau tour
@export var mana_gain_per_turn := 1
## Plafond de PA par tour
@export var max_mana: int
@export var all_cards: CardPile
@export var deck: CardPile
@export var discard: CardPile
@export var draw_pile: CardPile

var mana: int : set = set_mana
## PA maximum du tour en cours (augmente au fil du combat jusqu'à max_mana)
var turn_max_mana: int


func set_mana(value: int) -> void:
	mana = value
	stats_changed.emit()


func reset_mana() -> void:
	mana = max_mana


func get_turn_max_mana(turn: int) -> int:
	return mini(starting_mana + (turn - 1) * mana_gain_per_turn, max_mana)


func start_turn_mana(turn: int) -> void:
	turn_max_mana = get_turn_max_mana(turn)
	mana = turn_max_mana
	
	
func can_play_card(card: Card) -> bool:
	return mana >= card.cost
	
	
func create_instance() -> Resource:
	var instance: CharacterStats = self.duplicate()
	instance.health = max_health
	instance.block = 0
	instance.reset_mana()
	# Chaque carte possédée est un exemplaire unique (son niveau évolue par fusion).
	# La collection contient tous les exemplaires ; le deck en référence une partie.
	instance.all_cards = CardPile.new()
	instance.deck = CardPile.new()
	if instance.starting_deck:
		for card: Card in instance.starting_deck.cards:
			var owned := card.make_copy()
			instance.all_cards.cards.append(owned)
			instance.deck.cards.append(owned)
	instance.draw_pile = CardPile.new()
	instance.discard = CardPile.new()
	return instance

func take_damage(damage: int, ignore_block: bool = false) -> void:
	var initial_health := health
	super.take_damage(damage, ignore_block)
	if initial_health > health:
		Events.player_hit.emit()
