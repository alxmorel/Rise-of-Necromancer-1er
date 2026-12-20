extends Node
## Progression persistante : niveau du joueur, talents, collection (fusion, recyclage,
## fabrication) et garantie de rareté. Le Run lie ici le personnage et l'or courants via bind().

const TALENTS := {
	"os": {"name": "Os", "desc": "+%d Bloc au début de chaque combat", "per_rank": 3, "max": 5},
	"sang": {"name": "Sang", "desc": "+%d PV max", "per_rank": 5, "max": 5},
	"ombre": {"name": "Ombre", "desc": "+%d%% de dégâts infligés", "per_rank": 8, "max": 5},
}
const TALENT_ORDER: Array[String] = ["os", "sang", "ombre"]

## Essence rendue par le recyclage d'une carte de niveau 1, selon sa rareté
const ESSENCE_VALUE := {
	Card.Rarity.COMMON: 5,
	Card.Rarity.UNCOMMON: 15,
	Card.Rarity.RARE: 40,
	Card.Rarity.EPIC: 100,
	Card.Rarity.LEGENDARY: 250,
}
## Essence nécessaire pour fabriquer une carte découverte
const CRAFT_COST := {
	Card.Rarity.COMMON: 30,
	Card.Rarity.UNCOMMON: 80,
	Card.Rarity.RARE: 200,
	Card.Rarity.EPIC: 500,
	Card.Rarity.LEGENDARY: 1200,
}
const FUSION_GOLD_PER_LEVEL := 15
## Le deck ne peut pas descendre sous ce nombre de cartes à cause d'une fusion
const MIN_DECK_SIZE := 5
## Une carte rare (ou mieux) est garantie au bout de ce nombre de combats sans
const RARE_PITY := 8

var progress: PlayerProgress
var character: CharacterStats
var run_stats: RunStats


func bind(new_character: CharacterStats, new_run_stats: RunStats, new_progress: PlayerProgress) -> void:
	character = new_character
	run_stats = new_run_stats
	progress = new_progress if new_progress else PlayerProgress.new()
	if character and character.all_cards:
		for card: Card in character.all_cards.cards:
			progress.discover(card.id)
	Events.player_xp_changed.emit(progress.xp, progress.xp_to_next_level(), progress.level)
	Events.talents_changed.emit()
	Events.essence_changed.emit(progress.essence)


func is_bound() -> bool:
	return progress != null and character != null


## Sauvegarde automatique après une action de progression (talent, fusion...)
func request_save() -> void:
	var run := get_tree().get_first_node_in_group("run")
	if run and run.has_method("save_game"):
		run.save_game("auto_save")


# --- Niveau du joueur -------------------------------------------------------

## Ajoute de l'XP et applique les montées de niveau. Renvoie la liste des bonus obtenus.
func add_xp(amount: int) -> Array[String]:
	var bonuses: Array[String] = []
	if not progress or amount <= 0:
		return bonuses
	progress.xp += amount
	while progress.xp >= progress.xp_to_next_level():
		progress.xp -= progress.xp_to_next_level()
		progress.level += 1
		var level_bonuses := _apply_level_rewards(progress.level)
		bonuses.append_array(level_bonuses)
		Events.player_leveled_up.emit(progress.level, level_bonuses)
	Events.player_xp_changed.emit(progress.xp, progress.xp_to_next_level(), progress.level)
	return bonuses


func _apply_level_rewards(level: int) -> Array[String]:
	var bonuses: Array[String] = []
	if character:
		character.max_health += PlayerProgress.HEALTH_PER_LEVEL
		character.health = character.max_health
	bonuses.append("+%d PV max (PV restaurés)" % PlayerProgress.HEALTH_PER_LEVEL)
	progress.talent_points += 1
	bonuses.append("+1 point de talent")
	if (level - 1) % PlayerProgress.DECK_SLOT_EVERY == 0:
		bonuses.append("+1 place dans le deck (%d cartes)" % progress.get_deck_size())
	if level % PlayerProgress.MANA_EVERY == 0 and character:
		character.max_mana += 1
		bonuses.append("+1 PA max (%d)" % character.max_mana)
	return bonuses


func get_deck_size() -> int:
	return progress.get_deck_size() if progress else PlayerProgress.BASE_DECK_SIZE


# --- Talents ----------------------------------------------------------------

func get_talent_rank(talent_id: String) -> int:
	return progress.get_talent_rank(talent_id) if progress else 0


func can_raise_talent(talent_id: String) -> bool:
	return progress != null and progress.talent_points > 0 \
		and get_talent_rank(talent_id) < int(TALENTS[talent_id].max)


func raise_talent(talent_id: String) -> bool:
	if not can_raise_talent(talent_id):
		return false
	progress.talents[talent_id] = get_talent_rank(talent_id) + 1
	progress.talent_points -= 1
	if talent_id == "sang" and character:
		var bonus: int = TALENTS.sang.per_rank
		character.max_health += bonus
		character.health += bonus
	Events.talents_changed.emit()
	return true


func get_talent_description(talent_id: String, ranks: int = -1) -> String:
	if ranks < 0:
		ranks = get_talent_rank(talent_id)
	var talent: Dictionary = TALENTS[talent_id]
	return talent.desc % (int(talent.per_rank) * ranks)


## Bloc offert au premier tour de chaque combat (talent Os)
func get_start_block() -> int:
	return get_talent_rank("os") * int(TALENTS.os.per_rank)


## Multiplicateur de dégâts du joueur (talent Ombre)
func get_damage_multiplier() -> float:
	return 1.0 + get_talent_rank("ombre") * int(TALENTS.ombre.per_rank) / 100.0


# --- Collection -------------------------------------------------------------

func is_in_deck(card: Card) -> bool:
	return character != null and character.deck.cards.has(card)


## Ajoute une carte obtenue (récompense, achat...) à la collection
func add_card_to_collection(card: Card) -> void:
	if not character or not card:
		return
	character.all_cards.add_card(card)
	if progress and progress.discover(card.id):
		Events.card_discovered.emit(card)
	Events.collection_changed.emit()


## Exemplaires regroupés par carte et par niveau, triés par rareté puis par nom.
## Chaque entrée : {key, card, cards: Array[Card], in_deck: int}
func get_stacks() -> Array[Dictionary]:
	var by_key := {}
	var stacks: Array[Dictionary] = []
	if not character:
		return stacks
	for card: Card in character.all_cards.cards:
		var key := card.get_stack_key()
		if not by_key.has(key):
			by_key[key] = {"key": key, "card": card, "cards": [], "in_deck": 0}
			stacks.append(by_key[key])
		by_key[key].cards.append(card)
		if is_in_deck(card):
			by_key[key].in_deck += 1
	stacks.sort_custom(_sort_stacks)
	return stacks


func get_card_stack(key: String) -> Dictionary:
	for stack in get_stacks():
		if stack.key == key:
			return stack
	return {}


func _sort_stacks(a: Dictionary, b: Dictionary) -> bool:
	var ca: Card = a.card
	var cb: Card = b.card
	if ca.rarity != cb.rarity:
		return ca.rarity > cb.rarity
	if ca.title != cb.title:
		return ca.title < cb.title
	return ca.level > cb.level


func get_fusion_cost(card: Card) -> int:
	return FUSION_GOLD_PER_LEVEL * card.level


## Raison pour laquelle la fusion est impossible, ou "" si elle est possible
func get_fusion_block_reason(stack: Dictionary) -> String:
	if stack.is_empty():
		return "Carte introuvable"
	var card: Card = stack.card
	if card.is_max_level():
		return "Niveau maximum atteint"
	if stack.cards.size() < Card.FUSION_COPIES:
		return "Il faut %d exemplaires de même niveau" % Card.FUSION_COPIES
	if run_stats and run_stats.gold < get_fusion_cost(card):
		return "Pas assez d'or (%d)" % get_fusion_cost(card)
	var from_deck := _pick_for_consumption(stack.cards, Card.FUSION_COPIES).filter(is_in_deck).size()
	var deck_loss := maxi(from_deck - 1, 0)
	if from_deck > 0 and character.deck.cards.size() - deck_loss < MIN_DECK_SIZE:
		return "Le deck descendrait sous %d cartes" % MIN_DECK_SIZE
	return ""


## Fusionne FUSION_COPIES exemplaires identiques en un exemplaire de niveau supérieur.
## Si des exemplaires venaient du deck, la carte fusionnée y prend leur place.
func fuse(key: String) -> Card:
	var stack := get_card_stack(key)
	if get_fusion_block_reason(stack) != "":
		return null
	var consumed := _pick_for_consumption(stack.cards, Card.FUSION_COPIES)
	var was_in_deck := consumed.any(is_in_deck)
	var result: Card = (stack.card as Card).make_copy()
	result.level += 1
	for card: Card in consumed:
		character.all_cards.cards.erase(card)
		character.deck.cards.erase(card)
	character.all_cards.add_card(result)
	if was_in_deck:
		character.deck.add_card(result)
	else:
		character.deck.card_pile_size_changed.emit(character.deck.cards.size())
	if run_stats:
		run_stats.gold -= get_fusion_cost(stack.card)
	Events.collection_changed.emit()
	return result


## Exemplaires consommés en priorité hors du deck
func _pick_for_consumption(cards: Array, count: int) -> Array:
	var outside := cards.filter(func(c): return not is_in_deck(c))
	var inside := cards.filter(is_in_deck)
	return (outside + inside).slice(0, count)


func get_recycle_value(card: Card) -> int:
	return int(ESSENCE_VALUE[card.rarity] * pow(Card.FUSION_COPIES, card.level - 1))


## Seuls les exemplaires hors du deck peuvent être recyclés
func can_recycle(stack: Dictionary) -> bool:
	return not stack.is_empty() and stack.cards.size() > stack.in_deck


func recycle(key: String) -> int:
	var stack := get_card_stack(key)
	if not can_recycle(stack):
		return 0
	var card: Card = _pick_for_consumption(stack.cards, 1)[0]
	var value := get_recycle_value(card)
	character.all_cards.cards.erase(card)
	add_essence(value)
	Events.collection_changed.emit()
	return value


func add_essence(amount: int) -> void:
	if not progress:
		return
	progress.essence += amount
	Events.essence_changed.emit(progress.essence)


## Toutes les cartes existantes pour le personnage (une par identifiant), pour le codex
func get_codex() -> Array[Card]:
	var by_id := {}
	var codex: Array[Card] = []
	if not character:
		return codex
	for pile: CardPile in [character.starting_deck, character.draftable_cards]:
		if not pile:
			continue
		for card: Card in pile.cards:
			if card and not by_id.has(card.id):
				by_id[card.id] = true
				codex.append(card)
	codex.sort_custom(func(a: Card, b: Card):
		return a.title < b.title if a.rarity == b.rarity else a.rarity > b.rarity)
	return codex


func is_discovered(card: Card) -> bool:
	return progress != null and card.id in progress.discovered


func get_craft_cost(card: Card) -> int:
	return CRAFT_COST[card.rarity]


func get_craft_block_reason(template: Card) -> String:
	if not is_discovered(template):
		return "Carte pas encore découverte"
	if progress.essence < get_craft_cost(template):
		return "Pas assez d'essence (%d)" % get_craft_cost(template)
	return ""


func craft(template: Card) -> Card:
	if get_craft_block_reason(template) != "":
		return null
	var card := template.duplicate() as Card
	card.level = 1
	add_essence(-get_craft_cost(template))
	add_card_to_collection(card)
	return card


# --- Garantie de rareté -------------------------------------------------------

func is_rare_guaranteed() -> bool:
	return progress != null and progress.battles_since_rare >= RARE_PITY - 1


## À appeler avec les cartes proposées après un combat
func register_card_offer(cards: Array[Card]) -> void:
	if not progress:
		return
	if cards.any(func(c: Card): return c.rarity >= Card.Rarity.RARE):
		progress.battles_since_rare = 0
	else:
		progress.battles_since_rare += 1
