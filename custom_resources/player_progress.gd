class_name PlayerProgress
extends Resource
## Progression persistante du joueur : niveau, talents, essence, collection découverte.

const BASE_DECK_SIZE := 10
## Une place de deck en plus tous les N niveaux
const DECK_SLOT_EVERY := 3
## Un PA max en plus tous les N niveaux
const MANA_EVERY := 5
const HEALTH_PER_LEVEL := 3

@export var level := 1
@export var xp := 0
@export var talent_points := 0
## Rangs investis par talent (voir Progression.TALENTS)
@export var talents := {}
## Monnaie de l'atelier : obtenue en recyclant des cartes, sert à en fabriquer
@export var essence := 0
## Combats consécutifs sans carte rare (ou mieux) proposée, pour la garantie
@export var battles_since_rare := 0
## Identifiants des cartes déjà obtenues au moins une fois (codex)
@export var discovered: Array[String] = []
## Consommables possédés : identifiant -> quantité (voir Progression.CONSUMABLES)
@export var consumables := {}
## Cartes en vente chez le marchand : [{id, sold}]
@export var shop_stock: Array[Dictionary] = []
## Combats gagnés depuis le dernier arrivage du marchand
@export var battles_since_restock := 0


func xp_to_next_level() -> int:
	return int(100 * pow(1.25, level - 1))


func get_deck_size() -> int:
	return BASE_DECK_SIZE + (level - 1) / DECK_SLOT_EVERY


func get_talent_rank(talent_id: String) -> int:
	return int(talents.get(talent_id, 0))


func discover(card_id: String) -> bool:
	if card_id.is_empty() or card_id in discovered:
		return false
	discovered.append(card_id)
	return true
