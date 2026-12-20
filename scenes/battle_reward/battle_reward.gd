class_name BattleReward
extends Control

enum Type {GOLD, NEW_CARD, RELIC}

const CARD_REWARDS = preload("res://scenes/ui/card_rewards.tscn")
const REWARD_BUTTON = preload("res://scenes/ui/reward_button.tscn")
const GOLD_ICON := preload("res://art/gold.png")
const GOLD_TEXT := "%s pièces d'or"
const CARD_ICON := preload("res://art/card_box.png")
const CARD_TEXT := "Ajouter une carte"

@export var run_stats: RunStats
@export var character_stats: CharacterStats

@onready var rewards = %Rewards

func _ready() -> void:
	for node: Node in rewards.get_children():
		node.queue_free()


## Affiche l'XP gagnée sous le titre (la montée de niveau éventuelle a sa propre popup)
func show_xp_gain(amount: int, level: int) -> void:
	var label := Label.new()
	label.name = "XPGain"
	label.text = "+%d XP  (niveau %d)" % [amount, level]
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color(0.75, 0.6, 1.0))
	var title := $VBoxContainer/Label
	title.get_parent().add_child(label)
	title.get_parent().move_child(label, title.get_index() + 1)


func add_card_reward() -> void:
	var card_reward := REWARD_BUTTON.instantiate() as RewardButton
	card_reward.reward_icon = CARD_ICON
	card_reward.reward_text = CARD_TEXT
	card_reward.pressed.connect(_show_card_rewards)
	rewards.add_child.call_deferred(card_reward)

func _show_card_rewards() -> void:
	if not run_stats or not character_stats:
		return

	var card_rewards := CARD_REWARDS.instantiate() as CardRewards
	add_child(card_rewards)
	card_rewards.card_reward_selected.connect(_on_card_reward_taken)

	var card_reward_array: Array[Card] = []
	var available_cards: Array[Card] = character_stats.draftable_cards.cards.duplicate(true)

	# Garantie : après trop de combats sans carte rare, la première proposée l'est forcément
	var rare_guaranteed := Progression.is_rare_guaranteed()
	for i in run_stats.card_rewards:
		var rarity := _roll_rarity()
		if i == 0 and rare_guaranteed:
			rarity = maxi(rarity, Card.Rarity.RARE) as Card.Rarity
		_modify_weights(rarity)
		var picked_card := _get_random_available_card(available_cards, rarity)
		if picked_card:
			card_reward_array.append(picked_card)
			available_cards.erase(picked_card)

	Progression.register_card_offer(card_reward_array)
	card_rewards.rewards = card_reward_array
	card_rewards.show()


func _roll_rarity() -> Card.Rarity:
	var weights := run_stats.get_rarity_weights()
	var total := 0.0
	for weight: float in weights.values():
		total += weight
	var roll := randf_range(0.0, total)
	for rarity: Card.Rarity in weights:
		roll -= weights[rarity]
		if roll <= 0.0:
			return rarity
	return Card.Rarity.COMMON


func _modify_weights(rarity_rolled: Card.Rarity) -> void:
	# Plus on attend une rare, plus elle devient probable
	if rarity_rolled >= Card.Rarity.RARE:
		run_stats.rare_weight = RunStats.BASE_RARE_WEIGHT
	else:
		run_stats.rare_weight = clampf(run_stats.rare_weight + 0.3, run_stats.BASE_RARE_WEIGHT, 5.0)


func _get_random_available_card(available_cards: Array[Card], with_rarity: Card.Rarity) -> Card:
	var all_possible_cards := available_cards.filter(
		func(card: Card):
			return card.rarity == with_rarity
	)
	# Pas de carte de cette rareté : on prend la meilleure rareté inférieure disponible
	var fallback_rarity := with_rarity as int
	while all_possible_cards.is_empty() and fallback_rarity > Card.Rarity.COMMON:
		fallback_rarity -= 1
		all_possible_cards = available_cards.filter(func(card: Card): return card.rarity == fallback_rarity)
	# Pour une rare garantie, on préfère une rareté supérieure à une inférieure
	if with_rarity >= Card.Rarity.RARE and fallback_rarity < Card.Rarity.RARE:
		var better := available_cards.filter(func(card: Card): return card.rarity >= Card.Rarity.RARE)
		if not better.is_empty():
			all_possible_cards = better
	# Aucune carte de cette rareté : on se rabat sur n'importe quelle carte restante
	if all_possible_cards.is_empty():
		all_possible_cards = available_cards
	return all_possible_cards.pick_random() if not all_possible_cards.is_empty() else null


func _on_card_reward_taken(card: Card) -> void:
	if not character_stats or not card:
		return

	if Progression.is_bound():
		Progression.add_card_to_collection(card)
	else:
		character_stats.all_cards.add_card(card)


func add_gold_reward(amount: int) -> void:
	var gold_reward := REWARD_BUTTON.instantiate() as RewardButton
	gold_reward.reward_icon = GOLD_ICON
	gold_reward.reward_text = GOLD_TEXT % amount
	gold_reward.pressed.connect(_on_gold_reward_taken.bind(amount))
	rewards.add_child.call_deferred(gold_reward)

func _on_gold_reward_taken(amount: int) -> void:
	if not run_stats:
		return

	run_stats.gold += amount


func _on_back_button_pressed():
	MusicPlayer.stop()
	Events.battle_reward_exited.emit()
