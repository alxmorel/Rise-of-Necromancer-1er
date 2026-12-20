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

## --- Boutique ---
## Prix de base d'une carte au niveau 1 du joueur, selon sa rareté
const CARD_PRICE := {
	Card.Rarity.COMMON: 40,
	Card.Rarity.UNCOMMON: 75,
	Card.Rarity.RARE: 150,
	Card.Rarity.EPIC: 350,
	Card.Rarity.LEGENDARY: 800,
}
## Les prix augmentent de 8 % par niveau du joueur
const PRICE_GROWTH := 0.08
## Une carte vendue rapporte cette part de son prix (de base), multipliée par 3 par niveau de fusion
const SELL_RATIO := 0.25
const SHOP_SLOTS := 5
## Nouvel arrivage chez le marchand tous les N combats gagnés
const RESTOCK_BATTLES := 3
const REROLL_COST := 25
const ESSENCE_PACK_AMOUNT := 25
const ESSENCE_PACK_PRICE := 60
const BOOSTERS := {
	"standard": {"name": "Booster standard", "price": 100, "cards": 5, "min_rarity": Card.Rarity.COMMON,
		"best_min_rarity": Card.Rarity.UNCOMMON, "level": 1,
		"desc": "5 cartes au hasard, dont au moins une peu commune."},
	"premium": {"name": "Booster premium", "price": 260, "cards": 5, "min_rarity": Card.Rarity.UNCOMMON,
		"best_min_rarity": Card.Rarity.RARE, "level": 5,
		"desc": "5 cartes peu communes ou mieux, dont au moins une rare."},
}
const BOOSTER_ORDER: Array[String] = ["standard", "premium"]
const CONSUMABLES := {
	"potion_soin": {"name": "Potion de soin", "desc": "Rend %d PV en combat.", "amount": 12, "price": 30},
	"parchemin_pa": {"name": "Parchemin d'énergie", "desc": "+%d PA pour le tour en cours.", "amount": 2, "price": 40},
	"elixir_garde": {"name": "Élixir de garde", "desc": "+%d Bloc immédiatement.", "amount": 10, "price": 30},
}
const CONSUMABLE_ORDER: Array[String] = ["potion_soin", "parchemin_pa", "elixir_garde"]
const MAX_CONSUMABLE := 5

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


## Tire une carte de la rareté demandée dans la liste ; à défaut, la meilleure rareté
## inférieure disponible (ou supérieure si une rare est exigée), puis n'importe laquelle.
func pick_card_of_rarity(pool: Array[Card], rarity: Card.Rarity) -> Card:
	var candidates := pool.filter(func(card: Card): return card.rarity == rarity)
	var fallback := rarity as int
	while candidates.is_empty() and fallback > Card.Rarity.COMMON:
		fallback -= 1
		candidates = pool.filter(func(card: Card): return card.rarity == fallback)
	if rarity >= Card.Rarity.RARE and fallback < Card.Rarity.RARE:
		var better := pool.filter(func(card: Card): return card.rarity >= Card.Rarity.RARE)
		if not better.is_empty():
			candidates = better
	if candidates.is_empty():
		candidates = pool
	return candidates.pick_random() if not candidates.is_empty() else null


## Rareté tirée selon les poids de base, au moins min_rarity
func roll_rarity(min_rarity: Card.Rarity = Card.Rarity.COMMON) -> Card.Rarity:
	var weights := RunStats.new().get_rarity_weights()
	var total := 0.0
	for rarity: Card.Rarity in weights:
		if rarity >= min_rarity:
			total += weights[rarity]
	var roll := randf_range(0.0, total)
	for rarity: Card.Rarity in weights:
		if rarity < min_rarity:
			continue
		roll -= weights[rarity]
		if roll <= 0.0:
			return rarity
	return min_rarity


# --- Boutique -------------------------------------------------------------------

func get_price_multiplier() -> float:
	return 1.0 + PRICE_GROWTH * ((progress.level if progress else 1) - 1)


func get_gold() -> int:
	return run_stats.gold if run_stats else 0


func _spend_gold(amount: int) -> bool:
	if not run_stats or run_stats.gold < amount:
		return false
	run_stats.gold -= amount
	return true


func get_card_price(card: Card) -> int:
	return int(round(CARD_PRICE[card.rarity] * get_price_multiplier()))


func get_reroll_price() -> int:
	return int(round(REROLL_COST * get_price_multiplier()))


func get_booster_price(booster_id: String) -> int:
	return int(round(BOOSTERS[booster_id].price * get_price_multiplier()))


func get_consumable_price(consumable_id: String) -> int:
	return int(round(CONSUMABLES[consumable_id].price * get_price_multiplier()))


func get_essence_pack_price() -> int:
	return int(round(ESSENCE_PACK_PRICE * get_price_multiplier()))


func find_card_template(card_id: String) -> Card:
	for card in get_codex():
		if card.id == card_id:
			return card
	return null


## Cartes en vente : [{index, card, price, sold}]. Le premier appel remplit l'étal.
func get_shop_stock() -> Array[Dictionary]:
	var stock: Array[Dictionary] = []
	if not progress:
		return stock
	if progress.shop_stock.is_empty():
		restock_shop()
	for i in progress.shop_stock.size():
		var entry: Dictionary = progress.shop_stock[i]
		var card := find_card_template(entry.get("id", ""))
		if card:
			stock.append({"index": i, "card": card, "price": get_card_price(card), "sold": bool(entry.get("sold", false))})
	return stock


## Nouvel arrivage : SHOP_SLOTS cartes différentes, la dernière au moins peu commune
func restock_shop() -> void:
	if not progress:
		return
	var pool := get_codex()
	progress.shop_stock.clear()
	progress.battles_since_restock = 0
	for i in SHOP_SLOTS:
		if pool.is_empty():
			break
		var min_rarity := Card.Rarity.UNCOMMON if i == SHOP_SLOTS - 1 else Card.Rarity.COMMON
		var card := pick_card_of_rarity(pool, roll_rarity(min_rarity))
		pool.erase(card)
		progress.shop_stock.append({"id": card.id, "sold": false})
	Events.shop_changed.emit()


func reroll_shop() -> bool:
	if not _spend_gold(get_reroll_price()):
		return false
	restock_shop()
	return true


func battles_until_restock() -> int:
	return maxi(RESTOCK_BATTLES - (progress.battles_since_restock if progress else 0), 0)


func buy_shop_card(index: int) -> Card:
	var stock := get_shop_stock()
	if index < 0 or index >= stock.size() or stock[index].sold:
		return null
	if not _spend_gold(stock[index].price):
		return null
	var card := (stock[index].card as Card).duplicate() as Card
	card.level = 1
	progress.shop_stock[index].sold = true
	add_card_to_collection(card)
	Events.shop_changed.emit()
	return card


func get_booster_block_reason(booster_id: String) -> String:
	var booster: Dictionary = BOOSTERS[booster_id]
	if progress.level < int(booster.level):
		return "Disponible au niveau %d" % booster.level
	if get_gold() < get_booster_price(booster_id):
		return "Pas assez d'or"
	return ""


## Ouvre un booster : les cartes (doublons possibles, utiles pour la fusion) rejoignent la collection
func buy_booster(booster_id: String) -> Array[Card]:
	var cards: Array[Card] = []
	if get_booster_block_reason(booster_id) != "" or not _spend_gold(get_booster_price(booster_id)):
		return cards
	var booster: Dictionary = BOOSTERS[booster_id]
	var pool := get_codex()
	for i in int(booster.cards):
		var min_rarity: Card.Rarity = booster.best_min_rarity if i == int(booster.cards) - 1 else booster.min_rarity
		var template := pick_card_of_rarity(pool, roll_rarity(min_rarity))
		if not template:
			continue
		var card := template.duplicate() as Card
		card.level = 1
		cards.append(card)
		add_card_to_collection(card)
	Events.shop_changed.emit()
	return cards


func get_consumable_count(consumable_id: String) -> int:
	return int(progress.consumables.get(consumable_id, 0)) if progress else 0


func get_consumable_description(consumable_id: String) -> String:
	var item: Dictionary = CONSUMABLES[consumable_id]
	return item.desc % item.amount


func get_consumable_block_reason(consumable_id: String) -> String:
	if get_consumable_count(consumable_id) >= MAX_CONSUMABLE:
		return "Maximum %d" % MAX_CONSUMABLE
	if get_gold() < get_consumable_price(consumable_id):
		return "Pas assez d'or"
	return ""


func buy_consumable(consumable_id: String) -> bool:
	if get_consumable_block_reason(consumable_id) != "" or not _spend_gold(get_consumable_price(consumable_id)):
		return false
	progress.consumables[consumable_id] = get_consumable_count(consumable_id) + 1
	Events.consumables_changed.emit()
	Events.shop_changed.emit()
	return true


## Retire un consommable de l'inventaire ; l'effet est appliqué par l'interface de combat
func consume(consumable_id: String) -> bool:
	if get_consumable_count(consumable_id) <= 0:
		return false
	progress.consumables[consumable_id] = get_consumable_count(consumable_id) - 1
	Events.consumables_changed.emit()
	return true


func buy_essence_pack() -> bool:
	if not _spend_gold(get_essence_pack_price()):
		return false
	add_essence(ESSENCE_PACK_AMOUNT)
	Events.shop_changed.emit()
	return true


func get_sell_value(card: Card) -> int:
	return int(CARD_PRICE[card.rarity] * SELL_RATIO * pow(Card.FUSION_COPIES, card.level - 1))


## Vend un exemplaire hors du deck (mêmes règles que le recyclage)
func sell(key: String) -> int:
	var stack := get_card_stack(key)
	if not can_recycle(stack):
		return 0
	var card: Card = _pick_for_consumption(stack.cards, 1)[0]
	var value := get_sell_value(card)
	character.all_cards.cards.erase(card)
	if run_stats:
		run_stats.gold += value
	Events.collection_changed.emit()
	Events.shop_changed.emit()
	return value


## À appeler après chaque victoire : fait avancer l'arrivage du marchand
func on_battle_won() -> void:
	if not progress:
		return
	progress.battles_since_restock += 1
	if progress.battles_since_restock >= RESTOCK_BATTLES:
		restock_shop()
