class_name Card
extends Resource

enum Type {ATTACK, DEFEND, POWER, SKILL}
enum Rarity {COMMON, UNCOMMON, RARE}
enum Target {SELF, SINGLE_ENEMY, ALL_ENEMIES, EVERYONE}

const RARITY_COLORS :={
	Card.Rarity.COMMON: Color.LIGHT_GRAY,
	Card.Rarity.UNCOMMON: Color.REBECCA_PURPLE,
	Card.Rarity.RARE: Color.GOLD
}

static var cards_xp: Dictionary = {}

@export_group("Card Attributes")
@export var id: String
@export var title: String
@export var type: Type
@export var rarity: Rarity
@export var target: Target
@export var cost: int
@export var is_ephemeral: bool = false 

# Système d'XP
@export var level: int = 1
@export var current_xp: int = 0
@export var xp_to_next_level: int = 100
@export var times_played: int = 0

@export_group("Card Visuals")
@export var icon: Texture
@export_multiline var tooltip_text: String
@export var sound: AudioStream


signal card_leveled_up(new_level: int)
signal xp_updated(current_xp: int, xp_to_next: int, level: int)

func is_single_targeted() -> bool:
	return target == Target.SINGLE_ENEMY

func _get_targets(targets: Array[Node]) -> Array[Node]:
	if not targets:
		return []
		
	var tree := targets[0].get_tree()
	
	match target:
		Target.SELF:
			return tree.get_nodes_in_group("player")
		Target.ALL_ENEMIES:
			return tree.get_nodes_in_group("enemies")
		Target.EVERYONE:
			return tree.get_nodes_in_group("player") + tree.get_nodes_in_group("enemies")
		_:
			return []
			
			
func calculate_xp_gain() -> int:
	var total_effect_value := 0
	
	  # Parcourir les propriétés de la carte pour trouver les effets
	for property in get_property_list():
		if property.name.ends_with("_effect"):
			var effect = get(property.name)
			if effect is Effect:
				total_effect_value += effect.get_effect_value()
	
	# Base XP selon le type et la valeur de l'effet
	var base_xp := total_effect_value
	
	# Bonus selon la rareté
	var rarity_multiplier := 1.0
	#match rarity:
		#Rarity.COMMON: rarity_multiplier = 1.0
		#Rarity.UNCOMMON: rarity_multiplier = 1.2
		#Rarity.RARE: rarity_multiplier = 1.5
	
	# Bonus selon le coût de la carte
	var cost_multiplier := 1.0 + (cost * 0.1)
	
	return int(base_xp * rarity_multiplier * cost_multiplier)


func play(targets: Array[Node], char_stats: CharacterStats) -> void:
	Events.card_played.emit(self)
	char_stats.mana -= cost
	
	var should_double = false
	var mates = targets[0].get_tree().get_nodes_in_group("player")
	var player = targets[0].get_tree().get_nodes_in_group("player")[0]
	if player.has_method("get_double_next_attack"):
		should_double = player.get_double_next_attack()
			
	var effect_targets: Array[Node] = targets if is_single_targeted() else _get_targets(targets)
	await apply_effects(effect_targets, mates)
	if should_double and type == Type.ATTACK:
		await player.get_tree().create_timer(1).timeout
		# Les cibles tuées par le premier coup ont été libérées entre-temps
		var alive_targets := _alive(effect_targets)
		if not alive_targets.is_empty() and is_instance_valid(player):
			await apply_effects(alive_targets, _alive(mates))
		if is_instance_valid(player):
			player.set_double_next_attack(false)

	add_xp(calculate_xp_gain())


func _alive(nodes: Array[Node]) -> Array[Node]:
	return nodes.filter(func(n): return is_instance_valid(n) and not n.is_queued_for_deletion())


func apply_effects(_targets: Array[Node], _mates: Array[Node]) -> void:
	pass


func add_xp(amount: int) -> void:
	# Initialiser les données si c'est la première fois qu'on rencontre cet ID
	if not cards_xp.has(id):
		cards_xp[id] = {
			"current_xp": 0,
			"level": 1,
			"xp_to_next_level": 100,
			"times_played": 0
		}
	
	# Mettre à jour l'XP
	cards_xp[id].current_xp += amount
	cards_xp[id].times_played += 1
	
	# Synchroniser les valeurs de l'instance avec les données partagées
	current_xp = cards_xp[id].current_xp
	level = cards_xp[id].level
	xp_to_next_level = cards_xp[id].xp_to_next_level
	times_played = cards_xp[id].times_played
	
	xp_updated.emit(current_xp, xp_to_next_level, level)
	
	# Vérifier le level up
	while current_xp >= xp_to_next_level:
		level_up()


func level_up() -> void:
	level += 1
	current_xp -= xp_to_next_level
	xp_to_next_level = calculate_next_level_xp()
	
	# Mettre à jour les données partagées
	cards_xp[id].level = level
	cards_xp[id].current_xp = current_xp
	cards_xp[id].xp_to_next_level = xp_to_next_level
	
	card_leveled_up.emit(level)
	xp_updated.emit(current_xp, xp_to_next_level, level)

func calculate_next_level_xp() -> int:
	# Formule basique : chaque niveau suivant nécessite 20% plus d'XP
	return int(100 * pow(1.2, level - 1))
